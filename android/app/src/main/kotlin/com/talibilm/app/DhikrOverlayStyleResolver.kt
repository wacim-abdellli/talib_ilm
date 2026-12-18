package com.talibilm.app

import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.Typeface
import android.view.Gravity
import io.flutter.FlutterInjector

data class DhikrOverlayColors(
    val bgStart: Int,
    val bgEnd: Int,
    val border: Int,
    val text: Int,
    val meaning: Int,
    val accent: Int,
    val closeBg: Int,
)

data class DhikrOverlayStyleConfig(
    val colors: DhikrOverlayColors,
    val bodySp: Float,
    val meaningSp: Float,
    val labelSp: Float,
    val fontFamily: String,
    val widthFraction: Float,
    val minWidthDp: Int,
    val maxWidthDp: Int,
    val opacity: Float,
    val gravity: Int,
    val yOffsetDp: Int,
    val durationMs: Long,
    val showCategory: Boolean,
    val showMeaning: Boolean,
    val centerText: Boolean,
    val showProgress: Boolean,
)

/**
 * Resolves customized floating Dhikr card styles from Flutter SharedPreferences
 * (with optional test Intent overrides for instant WYSIWYG previews).
 *
 * Palette RGB values mirror `lib/app/theme/dhikr_overlay_palettes.dart` 1:1.
 */
object DhikrOverlayStyleResolver {
    private val typefaceCache = mutableMapOf<String, Typeface>()

    private fun colorsFor(key: String?): DhikrOverlayColors = when (key) {
        "emerald" -> DhikrOverlayColors(
            bgStart = Color.rgb(0x0C, 0x33, 0x27),
            bgEnd = Color.rgb(0x17, 0x52, 0x3F),
            border = Color.rgb(0x34, 0xD3, 0x99),
            text = Color.WHITE,
            meaning = Color.rgb(0xD9, 0xF3, 0xE7),
            accent = Color.rgb(0xA7, 0xF3, 0xD0),
            closeBg = Color.argb(0x33, 0xFF, 0xFF, 0xFF),
        )
        "obsidian" -> DhikrOverlayColors(
            bgStart = Color.rgb(0x0D, 0x0C, 0x0A),
            bgEnd = Color.rgb(0x1A, 0x17, 0x13),
            border = Color.rgb(0x6B, 0x58, 0x36),
            text = Color.rgb(0xFA, 0xF8, 0xF5),
            meaning = Color.rgb(0xCF, 0xC7, 0xBB),
            accent = Color.rgb(0xFB, 0xBF, 0x24),
            closeBg = Color.argb(0x28, 0xFF, 0xFF, 0xFF),
        )
        "ivory" -> DhikrOverlayColors(
            bgStart = Color.rgb(0xFA, 0xF8, 0xF5),
            bgEnd = Color.rgb(0xEF, 0xE7, 0xD8),
            border = Color.rgb(0xC7, 0xB3, 0x91),
            text = Color.rgb(0x1C, 0x19, 0x17),
            meaning = Color.rgb(0x4E, 0x46, 0x3E),
            accent = Color.rgb(0x8C, 0x58, 0x0B),
            closeBg = Color.argb(0x18, 0x1C, 0x19, 0x17),
        )
        "navy" -> DhikrOverlayColors(
            bgStart = Color.rgb(0x0F, 0x24, 0x3D),
            bgEnd = Color.rgb(0x1A, 0x3A, 0x60),
            border = Color.rgb(0x4B, 0x79, 0xA8),
            text = Color.WHITE,
            meaning = Color.rgb(0xD8, 0xE7, 0xF8),
            accent = Color.rgb(0xFD, 0xE6, 0x8A),
            closeBg = Color.argb(0x33, 0xFF, 0xFF, 0xFF),
        )
        "slate" -> DhikrOverlayColors(
            bgStart = Color.rgb(0x1E, 0x23, 0x28),
            bgEnd = Color.rgb(0x2F, 0x36, 0x3D),
            border = Color.rgb(0x5A, 0x64, 0x70),
            text = Color.rgb(0xFA, 0xF8, 0xF5),
            meaning = Color.rgb(0xCF, 0xD5, 0xDC),
            accent = Color.rgb(0xF5, 0xD0, 0x8A),
            closeBg = Color.argb(0x2E, 0xFF, 0xFF, 0xFF),
        )
        else -> DhikrOverlayColors(
            bgStart = Color.rgb(0x5C, 0x3A, 0x0E),
            bgEnd = Color.rgb(0x84, 0x54, 0x12),
            border = Color.rgb(0xDA, 0xAE, 0x5C),
            text = Color.WHITE,
            meaning = Color.rgb(0xFD, 0xEC, 0xC8),
            accent = Color.rgb(0xFF, 0xD7, 0x89),
            closeBg = Color.argb(0x33, 0xFF, 0xFF, 0xFF),
        )
    }

    fun resolve(prefs: SharedPreferences, intent: Intent? = null): DhikrOverlayStyleConfig {
        val colorKey = intent?.getStringExtra(EXTRA_COLOR_THEME)
            ?: prefs.getString("flutter.dhikr_moment_color_theme", "gold")
        val fontSizeKey = intent?.getStringExtra(EXTRA_FONT_SIZE)
            ?: prefs.getString("flutter.dhikr_moment_font_size", "medium")
        val fontFamilyKey = intent?.getStringExtra(EXTRA_FONT_FAMILY)
            ?: prefs.getString("flutter.dhikr_moment_font_family", "amiri")
            ?: "amiri"
        val widthKey = intent?.getStringExtra(EXTRA_CARD_WIDTH)
            ?: prefs.getString("flutter.dhikr_moment_card_width", "normal")
        val opacityPct = if (intent?.hasExtra(EXTRA_OPACITY_PCT) == true) {
            intent.getIntExtra(EXTRA_OPACITY_PCT, 100)
        } else {
            DhikrOverlayScheduler.readInt(prefs, "dhikr_moment_opacity_pct", 100)
        }.coerceIn(75, 100)
        val positionKey = intent?.getStringExtra(EXTRA_POSITION)
            ?: prefs.getString("flutter.dhikr_moment_position", "top")
        val durationSec = if (intent?.hasExtra(EXTRA_DURATION_SEC) == true) {
            intent.getIntExtra(EXTRA_DURATION_SEC, 6)
        } else {
            DhikrOverlayScheduler.readInt(prefs, "dhikr_moment_duration_sec", 6)
        }.coerceIn(3, 20)
        val showCategory = if (intent?.hasExtra(EXTRA_SHOW_CATEGORY) == true) {
            intent.getBooleanExtra(EXTRA_SHOW_CATEGORY, true)
        } else {
            prefs.getBoolean("flutter.dhikr_moment_show_category", true)
        }
        val showMeaning = if (intent?.hasExtra(EXTRA_SHOW_MEANING) == true) {
            intent.getBooleanExtra(EXTRA_SHOW_MEANING, true)
        } else {
            prefs.getBoolean("flutter.dhikr_moment_show_meaning", true)
        }
        val centerText = if (intent?.hasExtra(EXTRA_CENTER_TEXT) == true) {
            intent.getBooleanExtra(EXTRA_CENTER_TEXT, false)
        } else {
            prefs.getBoolean("flutter.dhikr_moment_center_text", false)
        }
        val showProgress = if (intent?.hasExtra(EXTRA_SHOW_PROGRESS) == true) {
            intent.getBooleanExtra(EXTRA_SHOW_PROGRESS, true)
        } else {
            prefs.getBoolean("flutter.dhikr_moment_show_progress", true)
        }

        val (bodySp, meaningSp, labelSp) = when (fontSizeKey) {
            "small" -> Triple(14f, 11f, 10f)
            "large" -> Triple(20f, 14f, 12f)
            "xlarge" -> Triple(23f, 15.5f, 13f)
            else -> Triple(17f, 12.5f, 11f)
        }

        val (widthFraction, minWidthDp, maxWidthDp) = when (widthKey) {
            "compact" -> Triple(0.78f, 220, 300)
            "wide" -> Triple(0.94f, 300, 400)
            else -> Triple(0.88f, 260, 355)
        }

        val (gravity, yOffsetDp) = when (positionKey) {
            "center" -> (Gravity.CENTER_VERTICAL or Gravity.CENTER_HORIZONTAL) to 0
            "bottom" -> (Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL) to 76
            else -> (Gravity.TOP or Gravity.CENTER_HORIZONTAL) to 48
        }

        return DhikrOverlayStyleConfig(
            colors = colorsFor(colorKey),
            bodySp = bodySp,
            meaningSp = meaningSp,
            labelSp = labelSp,
            fontFamily = fontFamilyKey,
            widthFraction = widthFraction,
            minWidthDp = minWidthDp,
            maxWidthDp = maxWidthDp,
            opacity = opacityPct / 100f,
            gravity = gravity,
            yOffsetDp = yOffsetDp,
            durationMs = durationSec * 1000L,
            showCategory = showCategory,
            showMeaning = showMeaning,
            centerText = centerText,
            showProgress = showProgress,
        )
    }

    fun applyOpacity(color: Int, opacity: Float): Int {
        val alpha = (Color.alpha(color) * opacity.coerceIn(0.75f, 1f)).toInt().coerceIn(0, 255)
        return Color.argb(alpha, Color.red(color), Color.green(color), Color.blue(color))
    }

    fun loadTypeface(context: Context, familyKey: String, bold: Boolean): Typeface {
        val cacheKey = "${familyKey}_${if (bold) "b" else "r"}"
        typefaceCache[cacheKey]?.let { return it }

        val assetPath = when (familyKey) {
            "cairo" -> if (bold) "assets/fonts/Cairo-Bold.ttf" else "assets/fonts/Cairo-Regular.ttf"
            "amiri" -> if (bold) "assets/fonts/Amiri-Bold.ttf" else "assets/fonts/Amiri-Regular.ttf"
            "scheherazade" -> if (bold) {
                "assets/fonts/ScheherazadeNew-Bold.ttf"
            } else {
                "assets/fonts/ScheherazadeNew-Regular.ttf"
            }
            else -> null
        }

        val loaded = if (assetPath != null) {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                val key = loader.getLookupKeyForAsset(assetPath)
                Typeface.createFromAsset(context.assets, key)
            } catch (_: Exception) {
                try {
                    Typeface.createFromAsset(context.assets, "flutter_assets/$assetPath")
                } catch (_: Exception) {
                    null
                }
            }
        } else {
            null
        }

        val resolved = loaded ?: Typeface.create(
            if (bold) "sans-serif-medium" else "sans-serif",
            if (bold) Typeface.BOLD else Typeface.NORMAL,
        )
        typefaceCache[cacheKey] = resolved
        return resolved
    }

    const val EXTRA_COLOR_THEME = "extra_dhikr_color_theme"
    const val EXTRA_FONT_SIZE = "extra_dhikr_font_size"
    const val EXTRA_FONT_FAMILY = "extra_dhikr_font_family"
    const val EXTRA_CARD_WIDTH = "extra_dhikr_card_width"
    const val EXTRA_OPACITY_PCT = "extra_dhikr_opacity_pct"
    const val EXTRA_POSITION = "extra_dhikr_position"
    const val EXTRA_DURATION_SEC = "extra_dhikr_duration_sec"
    const val EXTRA_SHOW_CATEGORY = "extra_dhikr_show_category"
    const val EXTRA_SHOW_MEANING = "extra_dhikr_show_meaning"
    const val EXTRA_CENTER_TEXT = "extra_dhikr_center_text"
    const val EXTRA_SHOW_PROGRESS = "extra_dhikr_show_progress"
}
