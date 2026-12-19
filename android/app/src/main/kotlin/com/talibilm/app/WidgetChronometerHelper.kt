package com.talibilm.app

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import java.util.Calendar
import java.util.Locale

object WidgetChronometerHelper {

    fun refreshAllWidgets(context: Context) {
        try {
            val appWidgetManager = AppWidgetManager.getInstance(context)
            val ribbonIds = appWidgetManager.getAppWidgetIds(
                ComponentName(context, RibbonWidgetProvider::class.java)
            )
            if (ribbonIds.isNotEmpty()) {
                RibbonWidgetProvider().onUpdate(context, appWidgetManager, ribbonIds)
            }
            val largeIds = appWidgetManager.getAppWidgetIds(
                ComponentName(context, LargeWidgetProvider::class.java)
            )
            if (largeIds.isNotEmpty()) {
                LargeWidgetProvider().onUpdate(context, appWidgetManager, largeIds)
            }
            val standardIds = appWidgetManager.getAppWidgetIds(
                ComponentName(context, StandardWidgetProvider::class.java)
            )
            if (standardIds.isNotEmpty()) {
                StandardWidgetProvider().onUpdate(context, appWidgetManager, standardIds)
            }
        } catch (_: Exception) {}
    }

    private data class PrayerColumnSpec(
        val key: String,
        val displayName: String,
        val adhanMs: Long,
        val iqamaMinutes: Int,
        val salahMinutes: Int,
        val color: Int,
        val iconRes: Int,
        val pillRes: Int,
        val colViewId: Int,
        val iconViewId: Int,
        val nameViewId: Int,
        val timeViewId: Int
    )

    fun setupChronometer(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences,
        providerClass: Class<*>,
        appWidgetOptions: Bundle? = null,
        overrideSpec: WidgetLayoutSpec.Spec? = null,
        scheduleAlarm: Boolean = true
    ) {
        try {
            val now = System.currentTimeMillis()
            val isLarge = providerClass.simpleName.contains("Large") ||
                providerClass.simpleName.contains("Standard")

            val spec = overrideSpec ?: WidgetResponsiveBinder.resolveSpec(
                context = context,
                options = appWidgetOptions,
                isLarge = isLarge
            )

            // 1. Resolve Light / Dark mode (supporting both in-app theme & OS Dark Mode)
            val isDark = WidgetPrayerScheduleResolver.resolveIsDark(context, widgetData)
            val cardBgRes = if (isDark) R.drawable.widget_card_dark else R.drawable.widget_card_light
            val heroBoxBgRes = if (isDark) R.drawable.widget_hero_box_dark else R.drawable.widget_hero_box_light
            val countdownBgRes = if (isDark) R.drawable.widget_countdown_badge_dark else R.drawable.widget_countdown_badge_light
            val activeColBgRes = if (isDark) R.drawable.widget_col_active_dark else R.drawable.widget_col_active_light

            val primaryTextColor = if (isDark) 0xFFF4EFE6.toInt() else 0xFF181612.toInt()
            val mutedTextColor = if (isDark) 0xFFA9A59C.toInt() else 0xFF5C574E.toInt()
            val goldColor = if (isDark) 0xFFE3B341.toInt() else 0xFF8C5E00.toInt()
            val dividerColor = if (isDark) 0xFF1F1F1F.toInt() else 0xFFE2DACB.toInt()

            try {
                views.setInt(R.id.widget_container, "setBackgroundResource", cardBgRes)
            } catch (_: Exception) {}

            if (isLarge) {
                try {
                    views.setInt(R.id.widget_hero_box, "setBackgroundResource", heroBoxBgRes)
                    views.setInt(R.id.widget_hero_icon_box, "setBackgroundResource", countdownBgRes)
                } catch (_: Exception) {}
            } else {
                try {
                    views.setInt(R.id.widget_divider, "setBackgroundColor", dividerColor)
                } catch (_: Exception) {}
            }

            // 2. Apply adaptive paddings & typography from WidgetLayoutSpec
            WidgetResponsiveBinder.applyResponsiveSizing(context, views, spec)

            // 3. Read today's schedule (prefs -> 7-day offline schedule_days -> country-aware solar fallback)
            val json = WidgetPrayerScheduleResolver.loadJsonPayload(widgetData)
            val schedule = WidgetPrayerScheduleResolver.resolveSchedule(widgetData, json, now)

            if (!schedule.scheduleValidForToday && schedule.fajrMs > 0L && now > schedule.fajrMs + 86_400_000L) {
                try {
                    val backgroundIntent = HomeWidgetBackgroundIntent.getBroadcast(
                        context,
                        android.net.Uri.parse("talibilm://refresh")
                    )
                    backgroundIntent.send()
                } catch (_: Exception) {}
            }

            // 4. Populate Arabic Hijri Date & City Name (always sanitized to Arabic)
            val fullHijri = WidgetPrayerScheduleResolver.resolveHijriDate(
                prefs = widgetData,
                json = json,
                nowMs = now,
                scheduleValidForToday = schedule.scheduleValidForToday,
                dayHijriOverride = schedule.dayHijriOverride
            )
            val compactHijri = fullHijri.replace(Regex("\\s*\\d{4}\\s*هـ?"), "").trim().ifEmpty { fullHijri }
            val displayHijri = if (!spec.useCompactHijri) fullHijri else compactHijri

            try {
                views.setViewVisibility(
                    R.id.widget_header_row,
                    if (isLarge && spec.hideLargeHeader) View.GONE else View.VISIBLE
                )
            } catch (_: Exception) {}

            val innerWidthDp = (spec.effectiveContentWidthDp - 2f * spec.containerPadHDp).coerceAtLeast(160f)
            val hijriBudgetDp = if (isLarge) {
                (innerWidthDp * 0.56f) - (if (spec.hideCalendarIcon) 0f else spec.headerIconDp + 6f)
            } else {
                (innerWidthDp * 0.42f) - (if (spec.hideCalendarIcon) 0f else spec.headerIconDp + 6f)
            }
            val fittedHijriDp = WidgetLayoutSpec.fitTextDp(spec.headerTextDp, displayHijri, hijriBudgetDp)

            try {
                views.setTextViewText(R.id.widget_hijri_date, displayHijri)
                views.setTextColor(R.id.widget_hijri_date, primaryTextColor)
                views.setTextViewTextSize(R.id.widget_hijri_date, android.util.TypedValue.COMPLEX_UNIT_DIP, fittedHijriDp)
            } catch (_: Exception) {}

            try {
                views.setViewVisibility(
                    R.id.widget_calendar_icon,
                    if (spec.hideCalendarIcon) View.GONE else View.VISIBLE
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    views.setInt(R.id.widget_calendar_icon, "setColorFilter", if (isLarge) goldColor else mutedTextColor)
                }
            } catch (_: Exception) {}

            if (isLarge) {
                val city = WidgetPrayerScheduleResolver.resolveCityName(widgetData, json)
                val cityBudgetDp = (innerWidthDp * 0.40f) - (if (spec.hideLocationIcon) 0f else spec.headerIconDp + 6f)
                val fittedCityDp = WidgetLayoutSpec.fitTextDp(spec.headerTextDp, city, cityBudgetDp)
                try {
                    views.setTextViewText(R.id.widget_city_name, city)
                    views.setTextColor(R.id.widget_city_name, mutedTextColor)
                    views.setTextViewTextSize(R.id.widget_city_name, android.util.TypedValue.COMPLEX_UNIT_DIP, fittedCityDp)
                } catch (_: Exception) {}
                try {
                    views.setViewVisibility(
                        R.id.widget_location_icon,
                        if (spec.hideLocationIcon) View.GONE else View.VISIBLE
                    )
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                        views.setInt(R.id.widget_location_icon, "setColorFilter", goldColor)
                    }
                } catch (_: Exception) {}
            }

            // 5. Evaluate active prayer phase & populate all views
            evaluateAndApplySchedule(
                context = context,
                views = views,
                widgetData = widgetData,
                now = now,
                providerClass = providerClass,
                isLarge = isLarge,
                isDark = isDark,
                spec = spec,
                primaryTextColor = primaryTextColor,
                mutedTextColor = mutedTextColor,
                countdownBgRes = countdownBgRes,
                activeColBgRes = activeColBgRes,
                schedule = schedule,
                scheduleAlarm = scheduleAlarm
            )
        } catch (_: Throwable) {}
    }

    private fun evaluateAndApplySchedule(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences,
        now: Long,
        providerClass: Class<*>,
        isLarge: Boolean,
        isDark: Boolean,
        spec: WidgetLayoutSpec.Spec,
        primaryTextColor: Int,
        mutedTextColor: Int,
        countdownBgRes: Int,
        activeColBgRes: Int,
        schedule: WidgetPrayerScheduleResolver.ResolvedSchedule,
        scheduleAlarm: Boolean
    ) {
        val cal = Calendar.getInstance().apply {
            timeInMillis = if (schedule.dhuhrMs > 0L) schedule.dhuhrMs else now
        }
        val isFriday = schedule.isFridayOverride ?: (cal.get(Calendar.DAY_OF_WEEK) == Calendar.FRIDAY)

        val iqamaFajr = WidgetPrayerScheduleResolver.getSafeInt(widgetData, "iqama_fajr_min", 25)
        val iqamaDhuhr = WidgetPrayerScheduleResolver.getSafeInt(widgetData, "iqama_dhuhr_min", if (isFriday) 25 else 20)
        val iqamaAsr = WidgetPrayerScheduleResolver.getSafeInt(widgetData, "iqama_asr_min", 20)
        val iqamaMaghrib = WidgetPrayerScheduleResolver.getSafeInt(widgetData, "iqama_maghrib_min", 10)
        val iqamaIsha = WidgetPrayerScheduleResolver.getSafeInt(widgetData, "iqama_isha_min", 15)

        val fajrColor = if (isDark) 0xFF38BDF8.toInt() else 0xFF0369A1.toInt()
        val dhuhrColor = if (isFriday) {
            if (isDark) 0xFF34D399.toInt() else 0xFF047857.toInt()
        } else {
            if (isDark) 0xFFE3B341.toInt() else 0xFF8C5E00.toInt()
        }
        val asrColor = if (isDark) 0xFFFB923C.toInt() else 0xFFB45309.toInt()
        val maghribColor = if (isDark) 0xFFF43F5E.toInt() else 0xFFBE123C.toInt()
        val ishaColor = if (isDark) 0xFFA78BFA.toInt() else 0xFF5B21B6.toInt()

        val dhuhrLabel = if (isFriday) "الجمعة" else "الظهر"
        val dhuhrIcon = if (isFriday) R.drawable.ic_prayer_jumua else R.drawable.ic_prayer_dhuhr
        val dhuhrPill = if (isFriday) R.drawable.widget_pill_jumua else R.drawable.widget_pill_dhuhr

        val columns = listOf(
            PrayerColumnSpec(
                key = "fajr",
                displayName = "الفجر",
                adhanMs = schedule.fajrMs,
                iqamaMinutes = iqamaFajr,
                salahMinutes = 15,
                color = fajrColor,
                iconRes = R.drawable.ic_prayer_fajr,
                pillRes = R.drawable.widget_pill_fajr,
                colViewId = R.id.col_fajr,
                iconViewId = R.id.icon_fajr,
                nameViewId = R.id.name_fajr,
                timeViewId = R.id.time_fajr
            ),
            PrayerColumnSpec(
                key = "dhuhr",
                displayName = dhuhrLabel,
                adhanMs = schedule.dhuhrMs,
                iqamaMinutes = iqamaDhuhr,
                salahMinutes = if (isFriday) 20 else 12,
                color = dhuhrColor,
                iconRes = dhuhrIcon,
                pillRes = dhuhrPill,
                colViewId = R.id.col_dhuhr,
                iconViewId = R.id.icon_dhuhr,
                nameViewId = R.id.name_dhuhr,
                timeViewId = R.id.time_dhuhr
            ),
            PrayerColumnSpec(
                key = "asr",
                displayName = "العصر",
                adhanMs = schedule.asrMs,
                iqamaMinutes = iqamaAsr,
                salahMinutes = 12,
                color = asrColor,
                iconRes = R.drawable.ic_prayer_asr,
                pillRes = R.drawable.widget_pill_asr,
                colViewId = R.id.col_asr,
                iconViewId = R.id.icon_asr,
                nameViewId = R.id.name_asr,
                timeViewId = R.id.time_asr
            ),
            PrayerColumnSpec(
                key = "maghrib",
                displayName = "المغرب",
                adhanMs = schedule.maghribMs,
                iqamaMinutes = iqamaMaghrib,
                salahMinutes = 10,
                color = maghribColor,
                iconRes = R.drawable.ic_prayer_maghrib,
                pillRes = R.drawable.widget_pill_maghrib,
                colViewId = R.id.col_maghrib,
                iconViewId = R.id.icon_maghrib,
                nameViewId = R.id.name_maghrib,
                timeViewId = R.id.time_maghrib
            ),
            PrayerColumnSpec(
                key = "isha",
                displayName = "العشاء",
                adhanMs = schedule.ishaMs,
                iqamaMinutes = iqamaIsha,
                salahMinutes = 12,
                color = ishaColor,
                iconRes = R.drawable.ic_prayer_isha,
                pillRes = R.drawable.widget_pill_isha,
                colViewId = R.id.col_isha,
                iconViewId = R.id.icon_isha,
                nameViewId = R.id.name_isha,
                timeViewId = R.id.time_isha
            )
        )

        val tomorrowFajrSpec = columns[0].copy(adhanMs = schedule.tomorrowFajrMs)

        val activeSpec: PrayerColumnSpec
        val activeIndex: Int
        val allTodayCompleted: Boolean
        val heroTitle: String
        val activeTimeLabel: String
        val statusText: String?
        val countdownTargetMs: Long?
        val countdownPrefix: String
        val nextTransitionMs: Long

        if (now < columns[0].adhanMs) {
            activeSpec = columns[0]
            activeIndex = 0
            allTodayCompleted = false
            heroTitle = "صلاة ${activeSpec.displayName}"
            activeTimeLabel = WidgetAlarmScheduler.formatTime12hWithPeriod(activeSpec.adhanMs)
            statusText = null
            countdownTargetMs = activeSpec.adhanMs
            countdownPrefix = "بعد"
            nextTransitionMs = activeSpec.adhanMs
        } else {
            var currentIdx = 0
            for (i in columns.indices.reversed()) {
                if (now >= columns[i].adhanMs) {
                    currentIdx = i
                    break
                }
            }

            val p = columns[currentIdx]
            val iqamaMs = p.adhanMs + (p.iqamaMinutes * 60_000L)
            val salahEndMs = iqamaMs + (p.salahMinutes * 60_000L)

            if (now < p.adhanMs + 60_000L) {
                activeSpec = p
                activeIndex = currentIdx
                allTodayCompleted = false
                heroTitle = if (p.displayName == "الجمعة") "أذان الجمعة" else "أذان ${p.displayName}"
                activeTimeLabel = WidgetAlarmScheduler.formatTime12hWithPeriod(p.adhanMs)
                statusText = "الأذان الآن"
                countdownTargetMs = null
                countdownPrefix = ""
                nextTransitionMs = p.adhanMs + 60_000L
            } else if (now < iqamaMs) {
                activeSpec = p
                activeIndex = currentIdx
                allTodayCompleted = false
                heroTitle = "صلاة ${p.displayName}"
                activeTimeLabel = "الإقامة ${WidgetAlarmScheduler.formatTime12hWithPeriod(iqamaMs)}"
                statusText = null
                countdownTargetMs = iqamaMs
                countdownPrefix = "الإقامة بعد"
                nextTransitionMs = iqamaMs
            } else if (now < salahEndMs) {
                activeSpec = p
                activeIndex = currentIdx
                allTodayCompleted = false
                heroTitle = "صلاة ${p.displayName}"
                activeTimeLabel = "وقت الصلاة"
                statusText = "تقام الصلاة الآن"
                countdownTargetMs = null
                countdownPrefix = ""
                nextTransitionMs = salahEndMs
            } else {
                if (currentIdx + 1 < columns.size) {
                    val nextP = columns[currentIdx + 1]
                    activeSpec = nextP
                    activeIndex = currentIdx + 1
                    allTodayCompleted = false
                    heroTitle = "صلاة ${nextP.displayName}"
                    activeTimeLabel = WidgetAlarmScheduler.formatTime12hWithPeriod(nextP.adhanMs)
                    statusText = null
                    countdownTargetMs = nextP.adhanMs
                    countdownPrefix = "بعد"
                    nextTransitionMs = nextP.adhanMs
                } else {
                    activeSpec = tomorrowFajrSpec
                    activeIndex = 0
                    allTodayCompleted = true
                    heroTitle = "صلاة الفجر"
                    activeTimeLabel = WidgetAlarmScheduler.formatTime12hWithPeriod(tomorrowFajrSpec.adhanMs)
                    statusText = null
                    countdownTargetMs = tomorrowFajrSpec.adhanMs
                    countdownPrefix = "بعد"
                    nextTransitionMs = tomorrowFajrSpec.adhanMs
                }
            }
        }

        // 1. Update Hero Prayer Title, Time & Icon
        val titleInnerWidthDp = (spec.effectiveContentWidthDp - 2f * spec.containerPadHDp).coerceAtLeast(160f)
        val titleBudgetDp = if (isLarge) titleInnerWidthDp * 0.44f else titleInnerWidthDp * 0.34f
        val fittedTitleDp = WidgetLayoutSpec.fitTextDp(spec.prayerTitleDp, heroTitle, titleBudgetDp)
        try {
            views.setTextViewText(R.id.widget_prayer_title, heroTitle)
            views.setTextColor(R.id.widget_prayer_title, if (isLarge) primaryTextColor else activeSpec.color)
            views.setTextViewTextSize(R.id.widget_prayer_title, android.util.TypedValue.COMPLEX_UNIT_DIP, fittedTitleDp)
        } catch (_: Exception) {}

        if (isLarge) {
            try {
                views.setTextViewText(R.id.widget_active_prayer_time, activeTimeLabel)
                views.setTextColor(R.id.widget_active_prayer_time, activeSpec.color)
                views.setTextViewText(
                    R.id.widget_next_label,
                    if (countdownPrefix == "الإقامة بعد") "انتظار الإقامة •" else "الصلاة القادمة •"
                )
                views.setTextColor(R.id.widget_next_label, mutedTextColor)
            } catch (_: Exception) {}
        }

        try {
            views.setImageViewResource(R.id.widget_prayer_icon, activeSpec.iconRes)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                views.setInt(R.id.widget_prayer_icon, "setColorFilter", activeSpec.color)
            }
            views.setViewVisibility(R.id.widget_prayer_icon, View.VISIBLE)
        } catch (_: Exception) {}

        // 2. Update Live Countdown Chronometer (with Android < 7.0 old-phone fallback) or Status Badge
        if (statusText != null) {
            try {
                views.setChronometer(R.id.widget_countdown, 0L, null, false)
                views.setViewVisibility(R.id.widget_countdown_box, View.GONE)
            } catch (_: Exception) {}

            try {
                views.setTextViewText(R.id.widget_status_badge, statusText)
                views.setTextColor(R.id.widget_status_badge, 0xFFFFFFFF.toInt())
                views.setInt(R.id.widget_status_badge, "setBackgroundResource", activeSpec.pillRes)
                views.setViewVisibility(R.id.widget_status_badge, View.VISIBLE)
            } catch (_: Exception) {}
        } else if (countdownTargetMs != null && countdownTargetMs > now) {
            try {
                views.setViewVisibility(R.id.widget_status_badge, View.GONE)
            } catch (_: Exception) {}

            val remainingMs = countdownTargetMs - now
            val chronometerBase = SystemClock.elapsedRealtime() + remainingMs
            val prefixLabel = when {
                isLarge -> if (countdownPrefix == "الإقامة بعد") "الإقامة بعد" else "الوقت المتبقي"
                spec.isNarrow && countdownPrefix == "الإقامة بعد" -> "إقامة"
                else -> countdownPrefix.ifEmpty { "بعد" }
            }

            try {
                views.setTextViewText(R.id.widget_countdown_prefix, prefixLabel)
                views.setTextColor(R.id.widget_countdown_prefix, mutedTextColor)

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometer(R.id.widget_countdown, chronometerBase, null, true)
                    views.setChronometerCountDown(R.id.widget_countdown, true)
                } else {
                    val totalMin = ((remainingMs + 59_999L) / 60_000L).coerceAtLeast(1L)
                    val hh = totalMin / 60L
                    val mm = totalMin % 60L
                    val staticStr = String.format(Locale.US, "%02d:%02d", hh, mm)
                    views.setChronometer(R.id.widget_countdown, SystemClock.elapsedRealtime(), staticStr, false)
                }
                views.setTextColor(R.id.widget_countdown, primaryTextColor)
                views.setInt(R.id.widget_countdown_box, "setBackgroundResource", countdownBgRes)
                views.setViewVisibility(R.id.widget_countdown_box, View.VISIBLE)
                views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
            } catch (_: Exception) {}
        } else {
            try {
                views.setChronometer(R.id.widget_countdown, 0L, null, false)
                views.setViewVisibility(R.id.widget_countdown_box, View.GONE)
                views.setViewVisibility(R.id.widget_status_badge, View.GONE)
            } catch (_: Exception) {}
        }

        // 3. Populate the 5 Daily Prayer Columns (Fajr -> Dhuhr -> Asr -> Maghrib -> Isha)
        for (i in columns.indices) {
            val col = columns[i]
            val isCurrent = (i == activeIndex)
            val isPast = if (allTodayCompleted) i != 0 else i < activeIndex

            val timeMs = if (allTodayCompleted && i == 0) tomorrowFajrSpec.adhanMs else col.adhanMs
            val timeStr = WidgetAlarmScheduler.formatTime12hCompact(timeMs)

            val iconColor = if (isPast && !isCurrent) mutedTextColor else col.color
            val nameColor = when {
                isCurrent -> col.color
                isPast -> mutedTextColor
                else -> primaryTextColor
            }
            val timeColor = when {
                isCurrent -> 0xFFFFFFFF.toInt()
                isPast -> mutedTextColor
                else -> primaryTextColor
            }

            try {
                views.setInt(
                    col.colViewId,
                    "setBackgroundResource",
                    if (isCurrent) activeColBgRes else 0
                )
            } catch (_: Exception) {}

            try {
                views.setViewVisibility(
                    col.iconViewId,
                    if (spec.hideStripIcons) View.GONE else View.VISIBLE
                )
                views.setImageViewResource(col.iconViewId, col.iconRes)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    views.setInt(col.iconViewId, "setColorFilter", iconColor)
                }
            } catch (_: Exception) {}

            try {
                views.setTextViewText(col.nameViewId, col.displayName)
                views.setTextColor(col.nameViewId, nameColor)
            } catch (_: Exception) {}

            try {
                views.setTextViewText(col.timeViewId, timeStr)
                views.setTextColor(col.timeViewId, timeColor)
                views.setInt(
                    col.timeViewId,
                    "setBackgroundResource",
                    if (isCurrent) col.pillRes else 0
                )
            } catch (_: Exception) {}
        }

        // 4. Schedule next alarm at min(nextPrayerTransition, nextMidnightRollover, nextPreNougatTick)
        val midnightMs = WidgetAlarmScheduler.nextMidnightEpochMs(now)
        var triggerMs = if (nextTransitionMs > now) minOf(nextTransitionMs, midnightMs) else midnightMs
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            triggerMs = minOf(triggerMs, now + 60_000L)
        }
        if (scheduleAlarm && triggerMs > now) {
            WidgetAlarmScheduler.schedulePrayerAlarm(context, triggerMs, providerClass)
        }
    }
}
