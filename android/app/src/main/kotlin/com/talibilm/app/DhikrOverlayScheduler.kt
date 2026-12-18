package com.talibilm.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Build
import android.provider.Settings
import java.util.Calendar

/**
 * Exact window-aware scheduler for the floating "لحظة ذكر" overlay on Android.
 *
 * Strictly enforces:
 * 1. Exact daily cap (`shownToday < timesPerDay`) — never exceeds the user's choice.
 * 2. Exact time window (`24h`, daytime, and overnight) — never intrudes during quiet hours.
 * 3. Uniform slot spacing matching Dart's `DhikrMomentService.scheduledMinutes` 1:1.
 */
object DhikrOverlayScheduler {
    const val ALARM_REQUEST_CODE = 8491
    private const val PREFS_FILE = "FlutterSharedPreferences"

    fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences(PREFS_FILE, Context.MODE_PRIVATE)

    fun readInt(prefs: SharedPreferences, key: String, fallback: Int): Int =
        (prefs.all["flutter.$key"] as? Number)?.toInt() ?: fallback

    fun readLong(prefs: SharedPreferences, key: String, fallback: Long): Long =
        (prefs.all["flutter.$key"] as? Number)?.toLong() ?: fallback

    fun isEnabled(prefs: SharedPreferences): Boolean =
        prefs.getBoolean("flutter.dhikr_moment_enabled", false)

    private fun startMinute(prefs: SharedPreferences): Int =
        readInt(prefs, "dhikr_moment_start_minutes", 0).coerceIn(0, 1439)

    private fun endMinute(prefs: SharedPreferences): Int =
        readInt(prefs, "dhikr_moment_end_minutes", 1440).coerceIn(1, 1440)

    private fun targetCount(prefs: SharedPreferences): Int =
        readInt(prefs, "dhikr_moment_times_per_day", 20).coerceIn(1, 50)

    private fun isAllDay(start: Int, end: Int): Boolean =
        start == 0 && end >= 1440

    private fun windowSpanMinutes(start: Int, end: Int): Int = when {
        isAllDay(start, end) -> 1440
        end > start -> end - start
        end < start -> (1440 - start) + end
        else -> 0
    }

    /**
     * Exact average gap between reminders matching Dart's preview text 1:1.
     */
    fun computeActiveIntervalMs(prefs: SharedPreferences): Long {
        val count = targetCount(prefs)
        val span = windowSpanMinutes(startMinute(prefs), endMinute(prefs))
        if (span <= 0) return 60 * 60_000L
        val intervalMs = (span.toLong() * 60_000L) / (count + 1)
        return intervalMs.coerceAtLeast(60_000L)
    }

    fun isWithinTimeWindow(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ): Boolean {
        val start = startMinute(prefs)
        val end = endMinute(prefs)
        if (isAllDay(start, end)) return true
        val nowMinute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)
        return if (end > start) {
            nowMinute in start..end
        } else if (end < start) {
            nowMinute >= start || nowMinute <= end
        } else {
            false
        }
    }

    private fun todayKey(now: Calendar = Calendar.getInstance()): Int =
        now.get(Calendar.YEAR) * 10000 +
            (now.get(Calendar.MONTH) + 1) * 100 +
            now.get(Calendar.DAY_OF_MONTH)

    fun getShownTodayCount(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ): Int {
        val key = todayKey(now)
        val savedKey = readInt(prefs, "dhikr_moment_day_key", 0)
        return if (savedKey == key) {
            readInt(prefs, "dhikr_moment_shown_today", 0).coerceAtLeast(0)
        } else {
            0
        }
    }

    fun canShowMoreToday(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ): Boolean = getShownTodayCount(prefs, now) < targetCount(prefs)

    fun recordShownNow(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ) {
        val key = todayKey(now)
        val prevCount = getShownTodayCount(prefs, now)
        prefs.edit()
            .putLong("flutter.dhikr_moment_day_key", key.toLong())
            .putLong("flutter.dhikr_moment_shown_today", (prevCount + 1).toLong())
            .putLong("flutter.dhikr_moment_last_shown_epoch_ms", System.currentTimeMillis())
            .putBoolean("flutter.dhikr_moment_pending_on_unlock", false)
            .apply()
    }

    fun markPendingOnUnlock(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ) {
        if (isWithinTimeWindow(prefs, now) && canShowMoreToday(prefs, now)) {
            prefs.edit()
                .putBoolean("flutter.dhikr_moment_pending_on_unlock", true)
                .apply()
        }
    }

    /**
     * Marks a fresh check ready without erasing today's real shown count,
     * so editing preferences mid-day never breaks the user's daily limit.
     */
    fun resetForImmediateSession(context: Context) {
        val p = prefs(context)
        val editor = p.edit()
            .putLong("flutter.dhikr_moment_last_shown_epoch_ms", 0L)
        if (isWithinTimeWindow(p) && canShowMoreToday(p)) {
            editor.putBoolean("flutter.dhikr_moment_pending_on_unlock", true)
        } else {
            editor.putBoolean("flutter.dhikr_moment_pending_on_unlock", false)
        }
        editor.apply()
    }

    fun isDueNow(
        prefs: SharedPreferences,
        isUnlockEvent: Boolean = false,
        now: Calendar = Calendar.getInstance(),
    ): Boolean {
        if (!isEnabled(prefs)) return false
        if (!isWithinTimeWindow(prefs, now)) return false
        if (!canShowMoreToday(prefs, now)) return false

        val lastShownMs = readLong(prefs, "dhikr_moment_last_shown_epoch_ms", 0L)
        val pendingOnUnlock = prefs.getBoolean("flutter.dhikr_moment_pending_on_unlock", false)
        if (pendingOnUnlock) return true
        if (lastShownMs <= 0L) return true

        val elapsed = System.currentTimeMillis() - lastShownMs
        if (elapsed < 0L) return true // Clock adjusted backwards

        val intervalMs = computeActiveIntervalMs(prefs)
        val threshold = if (isUnlockEvent) {
            (intervalMs / 2).coerceAtLeast(60_000L)
        } else {
            intervalMs
        }
        return elapsed >= threshold
    }

    private fun msUntilNextWindowStart(
        prefs: SharedPreferences,
        now: Calendar,
        forceTomorrow: Boolean,
    ): Long {
        val start = startMinute(prefs)
        val target = (now.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, start / 60)
            set(Calendar.MINUTE, start % 60)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
            if (forceTomorrow || !after(now)) {
                add(Calendar.DAY_OF_YEAR, 1)
            }
        }
        return (target.timeInMillis - now.timeInMillis).coerceAtLeast(60_000L)
    }

    fun computeNextDelayMs(
        prefs: SharedPreferences,
        now: Calendar = Calendar.getInstance(),
    ): Long {
        val intervalMs = computeActiveIntervalMs(prefs)
        if (!canShowMoreToday(prefs, now)) {
            return msUntilNextWindowStart(prefs, now, forceTomorrow = true)
        }
        if (!isWithinTimeWindow(prefs, now)) {
            return msUntilNextWindowStart(prefs, now, forceTomorrow = false)
        }

        val lastShownMs = readLong(prefs, "dhikr_moment_last_shown_epoch_ms", 0L)
        if (lastShownMs <= 0L) {
            return 10_000L
        }
        val elapsed = (now.timeInMillis - lastShownMs).coerceAtLeast(0L)
        val remainingInInterval = (intervalMs - elapsed).coerceIn(10_000L, intervalMs)
        val future = (now.clone() as Calendar).apply {
            timeInMillis += remainingInInterval
        }
        if (!isWithinTimeWindow(prefs, future)) {
            return msUntilNextWindowStart(prefs, now, forceTomorrow = false)
        }
        return remainingInInterval
    }

    fun scheduleNext(context: Context, delayMsOverride: Long? = null) {
        val p = prefs(context)
        if (!isEnabled(p)) {
            cancel(context)
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(context)) {
            cancel(context)
            return
        }

        val delayMs = (delayMsOverride ?: computeNextDelayMs(p)).coerceAtLeast(5_000L)
        val triggerAtMillis = System.currentTimeMillis() + delayMs

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, DhikrOverlayReceiver::class.java).apply {
            action = DhikrOverlayService.ACTION_ALARM_CHECK
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        try {
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }
            if (canExact && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setExact(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: Exception) {
            try {
                alarmManager.set(
                    AlarmManager.RTC_WAKEUP,
                    triggerAtMillis,
                    pendingIntent,
                )
            } catch (_: Exception) {}
        }
    }

    fun cancel(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val intent = Intent(context, DhikrOverlayReceiver::class.java).apply {
            action = DhikrOverlayService.ACTION_ALARM_CHECK
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            ALARM_REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        try {
            alarmManager.cancel(pendingIntent)
        } catch (_: Exception) {}
    }
}
