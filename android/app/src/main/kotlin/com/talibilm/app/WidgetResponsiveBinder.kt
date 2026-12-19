package com.talibilm.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import kotlin.math.roundToInt

/**
 * Bridges pure [WidgetLayoutSpec] calculations to Android [RemoteViews] bindings,
 * including layout-variant selection, dynamic API 31+ icon/margin scaling,
 * tablet centering, and Android 12+ responsive multi-size RemoteViews maps.
 */
object WidgetResponsiveBinder {

    fun selectLayoutRes(spec: WidgetLayoutSpec.Spec): Int = if (spec.isLarge) {
        when (spec.layoutVariant) {
            WidgetLayoutSpec.LayoutVariant.COMPACT -> R.layout.widget_large_layout_compact
            WidgetLayoutSpec.LayoutVariant.TALL -> R.layout.widget_large_layout_tall
            WidgetLayoutSpec.LayoutVariant.STANDARD -> R.layout.widget_large_layout
        }
    } else {
        when (spec.layoutVariant) {
            WidgetLayoutSpec.LayoutVariant.TALL -> R.layout.widget_ribbon_layout_tall
            else -> R.layout.widget_ribbon_layout
        }
    }

    fun buildResponsiveRemoteViews(
        context: Context,
        options: Bundle?,
        widgetData: SharedPreferences,
        providerClass: Class<*>,
        isLarge: Boolean,
        launchIntent: PendingIntent
    ): RemoteViews {
        val density = try {
            context.resources.displayMetrics.density
        } catch (_: Exception) {
            2.0f
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val rawSizes = extractRawSizeFs(options)
            if (rawSizes.isNotEmpty()) {
                val sizeMap = LinkedHashMap<SizeF, RemoteViews>(rawSizes.size)
                rawSizes.forEachIndexed { index, sizeF ->
                    val w = sizeF.width.roundToInt()
                    val h = sizeF.height.roundToInt()
                    if (w > 0 && h > 0) {
                        val spec = WidgetLayoutSpec.compute(
                            widthDp = w,
                            heightDp = h,
                            density = density,
                            isLarge = isLarge
                        )
                        val rv = buildSingleRemoteViews(
                            context = context,
                            spec = spec,
                            options = options,
                            widgetData = widgetData,
                            providerClass = providerClass,
                            launchIntent = launchIntent,
                            scheduleAlarm = (index == 0)
                        )
                        sizeMap[sizeF] = rv
                    }
                }
                if (sizeMap.isNotEmpty()) {
                    return RemoteViews(sizeMap)
                }
            }
        }

        val spec = resolveSpec(context = context, options = options, isLarge = isLarge)
        return buildSingleRemoteViews(
            context = context,
            spec = spec,
            options = options,
            widgetData = widgetData,
            providerClass = providerClass,
            launchIntent = launchIntent,
            scheduleAlarm = true
        )
    }

    private fun buildSingleRemoteViews(
        context: Context,
        spec: WidgetLayoutSpec.Spec,
        options: Bundle?,
        widgetData: SharedPreferences,
        providerClass: Class<*>,
        launchIntent: PendingIntent,
        scheduleAlarm: Boolean
    ): RemoteViews {
        val layoutRes = selectLayoutRes(spec)
        val views = RemoteViews(context.packageName, layoutRes)
        views.setOnClickPendingIntent(R.id.widget_container, launchIntent)
        WidgetChronometerHelper.setupChronometer(
            context = context,
            views = views,
            widgetData = widgetData,
            providerClass = providerClass,
            appWidgetOptions = options,
            overrideSpec = spec,
            scheduleAlarm = scheduleAlarm
        )
        return views
    }

    fun resolveSpec(
        context: Context,
        options: Bundle?,
        isLarge: Boolean,
        explicitSizeDp: Pair<Int, Int>? = null
    ): WidgetLayoutSpec.Spec {
        val density = try {
            context.resources.displayMetrics.density
        } catch (_: Exception) {
            2.0f
        }

        if (explicitSizeDp != null && explicitSizeDp.first > 0 && explicitSizeDp.second > 0) {
            return WidgetLayoutSpec.compute(
                widthDp = explicitSizeDp.first,
                heightDp = explicitSizeDp.second,
                density = density,
                isLarge = isLarge
            )
        }

        val isLandscape = try {
            context.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE
        } catch (_: Exception) {
            false
        }

        val minW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
        val maxW = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0) ?: 0
        val minH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0) ?: 0
        val maxH = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0) ?: 0

        val reportedSizes = extractReportedSizesDp(options)
        val (widthDp, heightDp) = WidgetLayoutSpec.resolveDimensionsDp(
            minWidthDp = minW,
            maxWidthDp = maxW,
            minHeightDp = minH,
            maxHeightDp = maxH,
            reportedSizesDp = reportedSizes,
            isLandscape = isLandscape,
            isLarge = isLarge
        )

        return WidgetLayoutSpec.compute(
            widthDp = widthDp,
            heightDp = heightDp,
            density = density,
            isLarge = isLarge
        )
    }

    @Suppress("DEPRECATION")
    private fun extractRawSizeFs(options: Bundle?): List<SizeF> {
        if (options == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return emptyList()
        }
        return try {
            val rawSizes: ArrayList<SizeF>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES, SizeF::class.java)
            } else {
                options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            }
            rawSizes?.filter { it.width > 0f && it.height > 0f } ?: emptyList()
        } catch (_: Exception) {
            emptyList()
        }
    }

    fun extractReportedSizesDp(options: Bundle?): List<Pair<Int, Int>> =
        extractRawSizeFs(options).mapNotNull { size ->
            val w = size.width.roundToInt()
            val h = size.height.roundToInt()
            if (w > 0 && h > 0) w to h else null
        }

    fun dpToPx(context: Context, dp: Float): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            dp,
            context.resources.displayMetrics
        ).toInt()

    fun applyResponsiveSizing(
        context: Context,
        views: RemoteViews,
        spec: WidgetLayoutSpec.Spec
    ) {
        // Ignore the phone's OS fontScale inside widgets by sizing in DIP so Arabic text &
        // prayer times stay proportional across every phone model & display-size setting.
        fun setTextDp(viewId: Int, dp: Float) {
            try {
                views.setTextViewTextSize(viewId, TypedValue.COMPLEX_UNIT_DIP, dp)
            } catch (_: Exception) {}
        }

        // Center card horizontally on ultra-wide tablet/foldable slots
        val outerInsetPx = dpToPx(context, spec.outerHorizontalInsetDp)
        try {
            views.setViewPadding(R.id.widget_root, outerInsetPx, 0, outerInsetPx, 0)
        } catch (_: Exception) {}

        val hPad = dpToPx(context, spec.containerPadHDp)
        val vPad = dpToPx(context, spec.containerPadVDp)
        try {
            views.setViewPadding(R.id.widget_container, hPad, vPad, hPad, vPad)
        } catch (_: Exception) {}

        setTextDp(R.id.widget_hijri_date, spec.headerTextDp)
        setTextDp(R.id.widget_prayer_title, spec.prayerTitleDp)
        setTextDp(R.id.widget_status_badge, spec.statusBadgeDp)
        setTextDp(R.id.widget_countdown, spec.countdownTextDp)
        setTextDp(R.id.widget_countdown_prefix, spec.countdownPrefixDp)

        if (spec.isLarge) {
            setTextDp(R.id.widget_city_name, spec.headerTextDp)
            setTextDp(R.id.widget_active_prayer_time, spec.activePrayerTimeDp)
            setTextDp(R.id.widget_next_label, spec.nextLabelDp)

            val heroH = dpToPx(context, spec.heroPadHDp)
            val heroV = dpToPx(context, spec.heroPadVDp)
            val cdH = dpToPx(context, spec.countdownPadHDp)
            val cdV = dpToPx(context, spec.countdownPadVDp)
            try {
                views.setViewPadding(R.id.widget_hero_box, heroH, heroV, heroH, heroV)
                views.setViewPadding(R.id.widget_countdown_box, cdH, cdV, cdH, cdV)
                views.setViewVisibility(R.id.widget_next_label, View.VISIBLE)
            } catch (_: Exception) {}
        } else {
            val cdH = dpToPx(context, spec.countdownPadHDp)
            val cdV = dpToPx(context, spec.countdownPadVDp)
            try {
                views.setViewPadding(R.id.widget_countdown_box, cdH, cdV, cdH, cdV)
            } catch (_: Exception) {}
        }

        val timeHPad = dpToPx(context, spec.timePillPadHDp)
        val timeVPad = dpToPx(context, spec.timePillPadVDp)
        val colVPad = dpToPx(context, spec.colPadVDp)

        val colSpecs = listOf(
            listOf(R.id.col_fajr, R.id.icon_fajr, R.id.name_fajr, R.id.time_fajr),
            listOf(R.id.col_dhuhr, R.id.icon_dhuhr, R.id.name_dhuhr, R.id.time_dhuhr),
            listOf(R.id.col_asr, R.id.icon_asr, R.id.name_asr, R.id.time_asr),
            listOf(R.id.col_maghrib, R.id.icon_maghrib, R.id.name_maghrib, R.id.time_maghrib),
            listOf(R.id.col_isha, R.id.icon_isha, R.id.name_isha, R.id.time_isha)
        )
        for (ids in colSpecs) {
            val colId = ids[0]
            val nameId = ids[2]
            val timeId = ids[3]
            try {
                views.setViewPadding(colId, 0, colVPad, 0, colVPad)
                views.setViewPadding(timeId, timeHPad, timeVPad, timeHPad, timeVPad)
            } catch (_: Exception) {}
            setTextDp(nameId, spec.colNameTextDp)
            setTextDp(timeId, spec.colTimeTextDp)
        }

        // Continuous dynamic icon & section-gap sizing on Android 12+ (API 31+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            applyDynamicApi31Dimensions(views, spec, colSpecs)
        }
    }

    private fun applyDynamicApi31Dimensions(
        views: RemoteViews,
        spec: WidgetLayoutSpec.Spec,
        colSpecs: List<List<Int>>
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        fun setSquareDp(viewId: Int, dp: Float) {
            try {
                views.setViewLayoutWidth(viewId, dp, TypedValue.COMPLEX_UNIT_DIP)
                views.setViewLayoutHeight(viewId, dp, TypedValue.COMPLEX_UNIT_DIP)
            } catch (_: Exception) {}
        }

        setSquareDp(R.id.widget_calendar_icon, spec.headerIconDp)
        setSquareDp(R.id.widget_prayer_icon, spec.heroIconDp)

        if (spec.isLarge) {
            setSquareDp(R.id.widget_location_icon, spec.headerIconDp)
            setSquareDp(R.id.widget_hero_icon_box, spec.heroIconBoxDp)
            try {
                val topGap = if (spec.hideLargeHeader) 0f else spec.sectionGapDp
                views.setViewLayoutMargin(
                    R.id.widget_hero_box,
                    RemoteViews.MARGIN_TOP,
                    topGap,
                    TypedValue.COMPLEX_UNIT_DIP
                )
                views.setViewLayoutMargin(
                    R.id.widget_hero_box,
                    RemoteViews.MARGIN_BOTTOM,
                    spec.sectionGapDp,
                    TypedValue.COMPLEX_UNIT_DIP
                )
            } catch (_: Exception) {}
        } else {
            try {
                views.setViewLayoutMargin(
                    R.id.widget_divider,
                    RemoteViews.MARGIN_TOP,
                    spec.sectionGapDp,
                    TypedValue.COMPLEX_UNIT_DIP
                )
                views.setViewLayoutMargin(
                    R.id.widget_divider,
                    RemoteViews.MARGIN_BOTTOM,
                    spec.sectionGapDp,
                    TypedValue.COMPLEX_UNIT_DIP
                )
            } catch (_: Exception) {}
        }

        for (ids in colSpecs) {
            setSquareDp(ids[1], spec.stripIconDp)
        }
    }
}
