package com.talibilm.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.TypedValue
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

    private data class WidgetFrameMetrics(
        val widthDp: Int,
        val heightDp: Int,
        val isNarrow: Boolean,
        val isUltraNarrow: Boolean,
        val isShortRibbon: Boolean,
        val hideStripIcons: Boolean,
        val hideLargeHeader: Boolean,
        val hideLargeNextLabel: Boolean
    )

    fun setupChronometer(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences,
        providerClass: Class<*>,
        appWidgetOptions: Bundle? = null
    ) {
        try {
            val now = System.currentTimeMillis()
            val isLarge = providerClass.simpleName.contains("Large") ||
                providerClass.simpleName.contains("Standard")

            val metrics = resolveFrameMetrics(context, appWidgetOptions, isLarge)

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

            // 2. Apply adaptive paddings & typography across phone sizes & launcher grids
            applyResponsiveSizing(context, views, isLarge, metrics)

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
            val displayHijri = if (isLarge && !metrics.isNarrow) fullHijri else compactHijri

            try {
                views.setViewVisibility(
                    R.id.widget_header_row,
                    if (isLarge && metrics.hideLargeHeader) View.GONE else View.VISIBLE
                )
            } catch (_: Exception) {}

            try {
                views.setTextViewText(R.id.widget_hijri_date, displayHijri)
                views.setTextColor(R.id.widget_hijri_date, primaryTextColor)
            } catch (_: Exception) {}

            try {
                views.setViewVisibility(
                    R.id.widget_calendar_icon,
                    if (metrics.isUltraNarrow || (!isLarge && metrics.isNarrow)) View.GONE else View.VISIBLE
                )
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    views.setInt(R.id.widget_calendar_icon, "setColorFilter", if (isLarge) goldColor else mutedTextColor)
                }
            } catch (_: Exception) {}

            if (isLarge) {
                val city = WidgetPrayerScheduleResolver.resolveCityName(widgetData, json)
                try {
                    views.setTextViewText(R.id.widget_city_name, city)
                    views.setTextColor(R.id.widget_city_name, mutedTextColor)
                } catch (_: Exception) {}
                try {
                    views.setViewVisibility(
                        R.id.widget_location_icon,
                        if (metrics.isUltraNarrow) View.GONE else View.VISIBLE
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
                metrics = metrics,
                primaryTextColor = primaryTextColor,
                mutedTextColor = mutedTextColor,
                countdownBgRes = countdownBgRes,
                activeColBgRes = activeColBgRes,
                schedule = schedule
            )
        } catch (_: Throwable) {}
    }

    private fun resolveFrameMetrics(
        context: Context,
        options: Bundle?,
        isLarge: Boolean
    ): WidgetFrameMetrics {
        val isLandscape = try {
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        } catch (_: Exception) {
            false
        }
        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val maxW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        val maxH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0

        val rawW = if (isLandscape) maxOf(maxW, minW) else if (minW > 0) minW else maxW
        val rawH = if (isLandscape) {
            if (minH > 0) minH else maxH
        } else {
            if (maxH > 0) maxH else minH
        }

        // Conservative compact default before first options broadcast so times never clip
        val widthDp = if (rawW > 0) rawW else 310
        val heightDp = if (rawH > 0) rawH else (if (isLarge) 130 else 80)

        val isNarrow = widthDp in 1..275
        val isUltraNarrow = widthDp in 1..235
        val isShortRibbon = !isLarge && heightDp in 1..104
        val hideStripIcons = if (isLarge) heightDp in 1..118 else heightDp in 1..72
        val hideLargeHeader = isLarge && heightDp in 1..104
        val hideLargeNextLabel = isLarge && heightDp in 1..100

        return WidgetFrameMetrics(
            widthDp = widthDp,
            heightDp = heightDp,
            isNarrow = isNarrow,
            isUltraNarrow = isUltraNarrow,
            isShortRibbon = isShortRibbon,
            hideStripIcons = hideStripIcons,
            hideLargeHeader = hideLargeHeader,
            hideLargeNextLabel = hideLargeNextLabel
        )
    }

    private fun dpToPx(context: Context, dp: Float): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp,
            context.resources.displayMetrics
        ).toInt()

    private fun applyResponsiveSizing(
        context: Context,
        views: RemoteViews,
        isLarge: Boolean,
        metrics: WidgetFrameMetrics
    ) {
        val fontScale = try {
            context.resources.configuration.fontScale
        } catch (_: Exception) {
            1.0f
        }
        // Only allow modest scaling when launcher height is generous; clamp on compact cells
        val gentleScale = if ((isLarge && metrics.heightDp >= 145) || (!isLarge && metrics.heightDp >= 120)) {
            fontScale.coerceIn(0.95f, 1.08f)
        } else {
            1.0f
        }

        fun setTextDp(viewId: Int, dp: Float) {
            try {
                views.setTextViewTextSize(viewId, TypedValue.COMPLEX_UNIT_DIP, dp * gentleScale)
            } catch (_: Exception) {}
        }

        val hPad = dpToPx(context, if (metrics.isNarrow) 8f else if (isLarge && metrics.heightDp >= 150) 13f else 10f)
        val vPad = dpToPx(
            context,
            when {
                isLarge && metrics.heightDp in 1..104 -> 4f
                isLarge && metrics.heightDp < 135 -> 5f
                isLarge -> 8f
                metrics.heightDp in 1..72 -> 2f
                metrics.heightDp < 120 -> 3f
                else -> 6f
            }
        )
        try {
            views.setViewPadding(R.id.widget_container, hPad, vPad, hPad, vPad)
        } catch (_: Exception) {}

        val headerSize = when {
            isLarge -> if (metrics.isNarrow) 10.5f else if (metrics.heightDp >= 96) 11.5f else 11f
            metrics.isNarrow -> 10f
            metrics.heightDp >= 120 -> 11.5f
            else -> 10.5f
        }
        val titleSize = when {
            isLarge && metrics.heightDp >= 155 && !metrics.isNarrow -> 15f
            isLarge && !metrics.isNarrow -> 13.5f
            isLarge -> 12f
            metrics.isNarrow -> 10f
            metrics.heightDp >= 120 -> 12f
            else -> 11f
        }
        val colNameSize = when {
            metrics.isUltraNarrow -> if (isLarge) 9.5f else 9f
            metrics.isNarrow -> if (isLarge) 10f else 9.5f
            isLarge && metrics.heightDp >= 150 -> 12f
            isLarge -> 10.5f
            metrics.heightDp >= 120 -> 11.5f
            metrics.heightDp in 1..72 -> 9.5f
            else -> 10f
        }
        val colTimeSize = when {
            metrics.isUltraNarrow -> if (isLarge) 9.5f else 9f
            metrics.isNarrow -> if (isLarge) 10f else 9.5f
            isLarge && metrics.heightDp >= 150 -> 11.5f
            isLarge -> 10.5f
            metrics.heightDp >= 120 -> 11f
            metrics.heightDp in 1..72 -> 9.5f
            else -> 10f
        }

        setTextDp(R.id.widget_hijri_date, headerSize)
        setTextDp(R.id.widget_prayer_title, titleSize)
        setTextDp(R.id.widget_status_badge, if (metrics.isNarrow) 9.5f else if (isLarge) 11f else 10f)
        setTextDp(R.id.widget_countdown, if (isLarge) (if (metrics.isNarrow) 12f else 13.5f) else (if (metrics.isNarrow) 9.5f else 10f))
        setTextDp(R.id.widget_countdown_prefix, if (isLarge) 9.5f else (if (metrics.isNarrow) 9f else 9.5f))

        if (isLarge) {
            setTextDp(R.id.widget_city_name, headerSize)
            setTextDp(R.id.widget_active_prayer_time, if (metrics.isNarrow) 10f else 11f)
            setTextDp(R.id.widget_next_label, if (metrics.isNarrow) 9.5f else 10.5f)
            val heroH = dpToPx(context, if (metrics.isNarrow) 7f else 10f)
            val heroV = dpToPx(context, if (metrics.heightDp < 120) 2.5f else 4f)
            try {
                views.setViewPadding(R.id.widget_hero_box, heroH, heroV, heroH, heroV)
                views.setViewVisibility(
                    R.id.widget_next_label,
                    if (metrics.hideLargeNextLabel) View.GONE else View.VISIBLE
                )
            } catch (_: Exception) {}
        } else {
            val cdH = dpToPx(context, if (metrics.isNarrow) 5f else 6.5f)
            val cdV = dpToPx(context, if (metrics.heightDp < 120) 0.5f else 1.5f)
            try {
                views.setViewPadding(R.id.widget_countdown_box, cdH, cdV, cdH, cdV)
            } catch (_: Exception) {}
        }

        val timeHPad = dpToPx(context, if (metrics.isUltraNarrow) 2.5f else if (metrics.isNarrow) 3.5f else if (isLarge) 5.5f else 5f)
        val timeVPad = dpToPx(
            context,
            when {
                isLarge -> if (metrics.heightDp < 115) 0.5f else 1f
                metrics.heightDp in 1..72 -> 0.5f
                metrics.heightDp < 120 -> 1f
                else -> 1.5f
            }
        )
        val colVPad = dpToPx(
            context,
            when {
                isLarge -> if (metrics.heightDp < 115) 1f else 2f
                metrics.heightDp in 1..72 -> 0.5f
                metrics.heightDp < 120 -> 1f
                else -> 2f
            }
        )

        val colPairs = listOf(
            Triple(R.id.col_fajr, R.id.name_fajr, R.id.time_fajr),
            Triple(R.id.col_dhuhr, R.id.name_dhuhr, R.id.time_dhuhr),
            Triple(R.id.col_asr, R.id.name_asr, R.id.time_asr),
            Triple(R.id.col_maghrib, R.id.name_maghrib, R.id.time_maghrib),
            Triple(R.id.col_isha, R.id.name_isha, R.id.time_isha)
        )
        for ((colId, nameId, timeId) in colPairs) {
            try {
                views.setViewPadding(colId, 0, colVPad, 0, colVPad)
                views.setViewPadding(timeId, timeHPad, timeVPad, timeHPad, timeVPad)
            } catch (_: Exception) {}
            setTextDp(nameId, colNameSize)
            setTextDp(timeId, colTimeSize)
        }
    }

    private fun evaluateAndApplySchedule(
        context: Context,
        views: RemoteViews,
        widgetData: SharedPreferences,
        now: Long,
        providerClass: Class<*>,
        isLarge: Boolean,
        isDark: Boolean,
        metrics: WidgetFrameMetrics,
        primaryTextColor: Int,
        mutedTextColor: Int,
        countdownBgRes: Int,
        activeColBgRes: Int,
        schedule: WidgetPrayerScheduleResolver.ResolvedSchedule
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
            activeTimeLabel = formatTime12hWithPeriod(activeSpec.adhanMs)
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
                activeTimeLabel = formatTime12hWithPeriod(p.adhanMs)
                statusText = "الأذان الآن"
                countdownTargetMs = null
                countdownPrefix = ""
                nextTransitionMs = p.adhanMs + 60_000L
            } else if (now < iqamaMs) {
                activeSpec = p
                activeIndex = currentIdx
                allTodayCompleted = false
                heroTitle = "صلاة ${p.displayName}"
                activeTimeLabel = "الإقامة ${formatTime12hWithPeriod(iqamaMs)}"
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
                    activeTimeLabel = formatTime12hWithPeriod(nextP.adhanMs)
                    statusText = null
                    countdownTargetMs = nextP.adhanMs
                    countdownPrefix = "بعد"
                    nextTransitionMs = nextP.adhanMs
                } else {
                    activeSpec = tomorrowFajrSpec
                    activeIndex = 0
                    allTodayCompleted = true
                    heroTitle = "صلاة الفجر"
                    activeTimeLabel = formatTime12hWithPeriod(tomorrowFajrSpec.adhanMs)
                    statusText = null
                    countdownTargetMs = tomorrowFajrSpec.adhanMs
                    countdownPrefix = "بعد"
                    nextTransitionMs = tomorrowFajrSpec.adhanMs
                }
            }
        }

        // 1. Update Hero Prayer Title, Time & Icon
        try {
            views.setTextViewText(R.id.widget_prayer_title, heroTitle)
            views.setTextColor(R.id.widget_prayer_title, if (isLarge) primaryTextColor else activeSpec.color)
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
                metrics.isNarrow && countdownPrefix == "الإقامة بعد" -> "إقامة"
                else -> countdownPrefix.ifEmpty { "بعد" }
            }

            try {
                views.setTextViewText(R.id.widget_countdown_prefix, prefixLabel)
                views.setTextColor(R.id.widget_countdown_prefix, mutedTextColor)

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    views.setChronometer(R.id.widget_countdown, chronometerBase, null, true)
                    views.setChronometerCountDown(R.id.widget_countdown, true)
                } else {
                    // Android 5.0–6.0 lacks countdown Chronometer; display clean static HH:MM remaining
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
            val isPast = if (allTodayCompleted) {
                i != 0
            } else {
                i < activeIndex
            }

            val timeMs = if (allTodayCompleted && i == 0) tomorrowFajrSpec.adhanMs else col.adhanMs
            val timeStr = formatTime12hCompact(timeMs)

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
                    if (metrics.hideStripIcons) View.GONE else View.VISIBLE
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
        val midnightMs = nextMidnightEpochMs(now)
        var triggerMs = if (nextTransitionMs > now) minOf(nextTransitionMs, midnightMs) else midnightMs
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            triggerMs = minOf(triggerMs, now + 60_000L)
        }
        if (triggerMs > now) {
            schedulePrayerAlarm(context, triggerMs, providerClass)
        }
    }

    private fun nextMidnightEpochMs(nowMs: Long): Long {
        val c = Calendar.getInstance().apply {
            timeInMillis = nowMs
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 5)
            set(Calendar.MILLISECOND, 0)
        }
        return c.timeInMillis
    }

    private fun formatTime12hCompact(epochMs: Long): String {
        if (epochMs <= 0L) return "--:--"
        val cal = Calendar.getInstance().apply { timeInMillis = epochMs }
        val hour24 = cal.get(Calendar.HOUR_OF_DAY)
        val minute = cal.get(Calendar.MINUTE)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        return String.format(Locale.US, "%02d:%02d", hour12, minute)
    }

    private fun formatTime12hWithPeriod(epochMs: Long): String {
        if (epochMs <= 0L) return "--:--"
        val cal = Calendar.getInstance().apply { timeInMillis = epochMs }
        val hour24 = cal.get(Calendar.HOUR_OF_DAY)
        val minute = cal.get(Calendar.MINUTE)
        val hour12 = if (hour24 % 12 == 0) 12 else hour24 % 12
        val period = if (hour24 >= 12) "م" else "ص"
        return String.format(Locale.US, "%02d:%02d %s", hour12, minute, period)
    }

    private fun schedulePrayerAlarm(
        context: Context,
        triggerEpochMs: Long,
        providerClass: Class<*>
    ) {
        if (triggerEpochMs <= System.currentTimeMillis()) return
        try {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
            val intent = Intent(context, providerClass).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                val appWidgetManager = AppWidgetManager.getInstance(context)
                val ids = appWidgetManager.getAppWidgetIds(ComponentName(context, providerClass))
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                providerClass.name.hashCode(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }
            if (canExact) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerEpochMs, pendingIntent)
                    } else {
                        alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerEpochMs, pendingIntent)
                    }
                    return
                } catch (_: SecurityException) {}
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerEpochMs, pendingIntent)
            } else {
                alarmManager.set(AlarmManager.RTC_WAKEUP, triggerEpochMs, pendingIntent)
            }
        } catch (_: Exception) {}
    }
}
