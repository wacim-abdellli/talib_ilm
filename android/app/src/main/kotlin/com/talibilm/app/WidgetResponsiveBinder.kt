package com.talibilm.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import kotlin.math.roundToInt

/**
 * Bridges pure [WidgetLayoutSpec] calculations to Android [RemoteViews] bindings.
 */
object WidgetResponsiveBinder {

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
    fun extractReportedSizesDp(options: Bundle?): List<Pair<Int, Int>> {
        if (options == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
            return emptyList()
        }
        return try {
            val rawSizes: ArrayList<SizeF>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES, SizeF::class.java)
            } else {
                options.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES)
            }
            rawSizes
                ?.mapNotNull { size ->
                    val w = size.width.roundToInt()
                    val h = size.height.roundToInt()
                    if (w > 0 && h > 0) w to h else null
                }
                ?: emptyList()
        } catch (_: Exception) {
            emptyList()
        }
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

        val colTriples = listOf(
            Triple(R.id.col_fajr, R.id.name_fajr, R.id.time_fajr),
            Triple(R.id.col_dhuhr, R.id.name_dhuhr, R.id.time_dhuhr),
            Triple(R.id.col_asr, R.id.name_asr, R.id.time_asr),
            Triple(R.id.col_maghrib, R.id.name_maghrib, R.id.time_maghrib),
            Triple(R.id.col_isha, R.id.name_isha, R.id.time_isha)
        )
        for ((colId, nameId, timeId) in colTriples) {
            try {
                views.setViewPadding(colId, 0, colVPad, 0, colVPad)
                views.setViewPadding(timeId, timeHPad, timeVPad, timeHPad, timeVPad)
            } catch (_: Exception) {}
            setTextDp(nameId, spec.colNameTextDp)
            setTextDp(timeId, spec.colTimeTextDp)
        }
    }
}
