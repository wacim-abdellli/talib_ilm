package com.talibilm.app

import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Pure Kotlin layout engine for Android home-screen prayer widgets.
 *
 * Has zero Android framework dependencies so every size class, display-size /
 * smallest-width scaling curve, padding distribution, and vertical balance
 * invariant can be verified on the JVM.
 */
object WidgetLayoutSpec {

    const val BASE_MAX_CONTENT_WIDTH_DP = 420
    const val MIN_READABLE_TEXT_DP = 9.0f

    const val LARGE_REF_HEIGHT_DP = 148f
    const val RIBBON_REF_HEIGHT_DP = 80f
    const val REF_WIDTH_DP = 310f

    enum class SizeClass {
        XS,
        S,
        M,
        L,
        XL
    }

    enum class LayoutVariant {
        COMPACT,
        STANDARD,
        TALL
    }

    data class Spec(
        val widthDp: Int,
        val heightDp: Int,
        val density: Float,
        val isLarge: Boolean,
        val widthClass: SizeClass,
        val heightClass: SizeClass,
        val layoutVariant: LayoutVariant,
        val heightScale: Float,
        val textScale: Float,
        val maxContentWidthDp: Int,
        val effectiveContentWidthDp: Int,
        val outerHorizontalInsetDp: Float,
        val containerPadHDp: Float,
        val containerPadVDp: Float,
        val sectionGapDp: Float,
        val heroPadHDp: Float,
        val heroPadVDp: Float,
        val countdownPadHDp: Float,
        val countdownPadVDp: Float,
        val colPadVDp: Float,
        val timePillPadHDp: Float,
        val timePillPadVDp: Float,
        val headerTextDp: Float,
        val prayerTitleDp: Float,
        val activePrayerTimeDp: Float,
        val nextLabelDp: Float,
        val statusBadgeDp: Float,
        val countdownTextDp: Float,
        val countdownPrefixDp: Float,
        val colNameTextDp: Float,
        val colTimeTextDp: Float,
        val headerIconDp: Float,
        val heroIconBoxDp: Float,
        val heroIconDp: Float,
        val stripIconDp: Float,
        val heroWeight: Float,
        val stripWeight: Float,
        val isNarrow: Boolean,
        val isUltraNarrow: Boolean,
        val useCompactHijri: Boolean,
        val hideCalendarIcon: Boolean,
        val hideLocationIcon: Boolean,
        val hideLargeHeader: Boolean,
        val hideStripIcons: Boolean
    )

    data class VerticalBalance(
        val availableInnerHeightDp: Float,
        val headerHeightDp: Float,
        val heroAllocatedHeightDp: Float,
        val stripAllocatedHeightDp: Float,
        val heroContentHeightDp: Float,
        val stripContentHeightDp: Float,
        val unassignedGapDp: Float,
        val spareRatio: Float,
        val fitsCell: Boolean
    )

    /**
     * Resolves widget `(widthDp, heightDp)` from API 31+ `OPTION_APPWIDGET_SIZES`
     * when present, falling back cleanly to `min/max` option bounds on older Android versions.
     */
    fun resolveDimensionsDp(
        minWidthDp: Int,
        maxWidthDp: Int,
        minHeightDp: Int,
        maxHeightDp: Int,
        reportedSizesDp: List<Pair<Int, Int>>,
        isLandscape: Boolean,
        isLarge: Boolean
    ): Pair<Int, Int> {
        val validSizes = reportedSizesDp.filter { (w, h) -> w > 0 && h > 0 }
        if (validSizes.isNotEmpty()) {
            val chosen = if (validSizes.size == 1) {
                validSizes.first()
            } else if (isLandscape) {
                validSizes.maxWith(compareBy<Pair<Int, Int>> { it.first }.thenBy { -it.second })
            } else {
                validSizes.minWith(compareBy<Pair<Int, Int>> { it.first }.thenBy { -it.second })
            }
            return chosen
        }

        val rawW = if (isLandscape) {
            max(maxWidthDp, minWidthDp)
        } else if (minWidthDp > 0) {
            minWidthDp
        } else {
            maxWidthDp
        }

        val rawH = if (isLandscape) {
            if (minHeightDp > 0) minHeightDp else maxHeightDp
        } else {
            if (maxHeightDp > 0) maxHeightDp else minHeightDp
        }

        val defaultH = if (isLarge) LARGE_REF_HEIGHT_DP.roundToInt() else RIBBON_REF_HEIGHT_DP.roundToInt()
        val widthDp = if (rawW > 0) rawW else REF_WIDTH_DP.roundToInt()
        val heightDp = if (rawH > 0) rawH else defaultH
        return widthDp to heightDp
    }

    fun compute(
        widthDp: Int,
        heightDp: Int,
        density: Float = 2.0f,
        isLarge: Boolean
    ): Spec {
        val safeW = max(widthDp, 180)
        val safeH = max(heightDp, if (isLarge) 80 else 44)
        val safeDensity = if (density.isFinite() && density > 0f) density else 2.0f

        val widthClass = classifyWidth(safeW)
        val heightClass = classifyHeight(safeH, isLarge)
        val layoutVariant = classifyVariant(safeH, isLarge)

        // Aspect-ratio-aware width cap:
        // - On a normal phone whose user increased "Smallest width" (e.g. 480-560dp) or set
        //   Display Size = Small, both widthDp and heightDp grow together (~460x220, ratio ~2.1),
        //   so the card fills its full cell proportionally and stays physically identical.
        // - On an ultra-wide tablet/foldable slot (e.g. 600x145, ratio > 3.0), the card caps its
        //   width and centers cleanly instead of stretching paper-thin.
        val aspectWidthCap = (safeH * (if (isLarge) 2.85f else 5.20f)).roundToInt()
        val maxContentWidthDp = max(BASE_MAX_CONTENT_WIDTH_DP, aspectWidthCap)
        val effectiveContentWidthDp = min(safeW, maxContentWidthDp)
        val outerHorizontalInsetDp = if (safeW > maxContentWidthDp) {
            (safeW - maxContentWidthDp) / 2f
        } else {
            0f
        }

        // Continuous cell-proportional scaling makes the widget independent of OS Display Size,
        // Developer Options "Smallest width" dp overrides, and OS Font Size.
        val refHeight = if (isLarge) LARGE_REF_HEIGHT_DP else RIBBON_REF_HEIGHT_DP
        val heightScale = (safeH / refHeight).coerceIn(0.76f, 1.55f)
        val widthScaleCap = (effectiveContentWidthDp / REF_WIDTH_DP).coerceIn(0.76f, 1.50f)
        val textScale = min(heightScale, widthScaleCap).coerceIn(0.76f, 1.48f)

        val isUltraNarrow = effectiveContentWidthDp <= 240
        val isNarrow = effectiveContentWidthDp <= 275

        val hideLargeHeader = isLarge && safeH <= 84
        val hideStripIcons = if (isLarge) safeH <= 92 else safeH <= 52
        val hideCalendarIcon = isUltraNarrow || (!isLarge && isNarrow)
        val hideLocationIcon = isUltraNarrow
        val useCompactHijri = !isLarge || isNarrow

        val containerPadHDp = when (widthClass) {
            SizeClass.XS -> 6f
            SizeClass.S -> 8f
            else -> ((if (isLarge) 11f else 10f) * widthScaleCap.coerceIn(0.9f, 1.35f)).coerceIn(8.5f, 16.0f)
        }

        val containerPadVDp = if (isLarge) {
            (6.0f * heightScale).coerceIn(3.0f, 13.0f)
        } else {
            (3.5f * heightScale).coerceIn(1.5f, 8.5f)
        }

        val sectionGapDp = if (isLarge) {
            (5.0f * heightScale).coerceIn(2.0f, 11.0f)
        } else {
            (2.0f * heightScale).coerceIn(1.0f, 5.0f)
        }

        val heroPadHDp = when (widthClass) {
            SizeClass.XS -> 6.5f
            SizeClass.S -> 8.0f
            else -> (10.0f * textScale).coerceIn(8.5f, 16.0f)
        }
        val heroPadVDp = if (isLarge) {
            (4.8f * heightScale).coerceIn(2.0f, 11.5f)
        } else {
            (1.5f * heightScale).coerceIn(0.5f, 3.5f)
        }

        val countdownPadHDp = if (isLarge) {
            (10.0f * textScale).coerceIn(6.5f, 16.0f)
        } else {
            (6.0f * textScale).coerceIn(4.0f, 9.5f)
        }
        val countdownPadVDp = if (isLarge) {
            (3.2f * heightScale).coerceIn(1.5f, 7.5f)
        } else {
            (1.2f * heightScale).coerceIn(0.5f, 3.2f)
        }

        val colPadVDp = if (isLarge) {
            (2.8f * heightScale).coerceIn(1.0f, 8.5f)
        } else {
            (1.5f * heightScale).coerceIn(0.5f, 4.5f)
        }

        val timePillPadHDp = when (widthClass) {
            SizeClass.XS -> 2.5f
            SizeClass.S -> 3.5f
            else -> ((if (isLarge) 5.5f else 5.0f) * widthScaleCap.coerceIn(0.9f, 1.35f)).coerceIn(3.5f, 9.0f)
        }

        val clampedTimePillPadVDp = ((if (isLarge) 1.5f else 1.0f) * heightScale).coerceIn(0.5f, 3.8f)

        // Typography — every text size strictly >= MIN_READABLE_TEXT_DP (9.0dp) and scales up on
        // tall/high-smallest-width cells so the card looks physically consistent across display settings.
        val headerTextDp = textDp(if (isLarge) 11.5f else 10.5f, textScale, 9.0f, 17.0f)
        val prayerTitleDp = textDp(if (isLarge) 14.0f else 11.2f, textScale, 10.0f, 21.0f)
        val activePrayerTimeDp = textDp(11.0f, textScale, 9.0f, 16.5f)
        val nextLabelDp = textDp(10.5f, textScale, 9.0f, 15.5f)
        val statusBadgeDp = textDp(if (isLarge) 11.0f else 10.0f, textScale, 9.0f, 16.5f)
        val countdownTextDp = textDp(if (isLarge) 13.5f else 10.2f, textScale, 9.5f, 20.0f)
        val countdownPrefixDp = textDp(if (isLarge) 9.8f else 9.5f, textScale, MIN_READABLE_TEXT_DP, 14.5f)
        val colNameTextDp = textDp(if (isLarge) 11.5f else 10.0f, textScale, MIN_READABLE_TEXT_DP, 17.0f)
        val colTimeTextDp = textDp(if (isLarge) 11.0f else 10.0f, textScale, MIN_READABLE_TEXT_DP, 16.5f)

        // Icon dimensions
        val headerIconDp = ((if (isLarge) 12.5f else 11.0f) * textScale).coerceIn(9.5f, 19.0f)
        val heroIconBoxDp = (28.0f * textScale).coerceIn(22.0f, 44.0f)
        val heroIconDp = ((if (isLarge) 16.5f else 12.0f) * textScale).coerceIn(10.5f, 25.0f)
        val stripIconDp = ((if (isLarge) 15.0f else 10.5f) * textScale).coerceIn(9.5f, 23.0f)

        // Vertical weight split between hero box and prayer strip on Large widgets.
        val (heroWeight, stripWeight) = if (isLarge) {
            when (layoutVariant) {
                LayoutVariant.COMPACT -> 0.44f to 0.56f
                LayoutVariant.STANDARD -> 0.44f to 0.56f
                LayoutVariant.TALL -> 0.42f to 0.58f
            }
        } else {
            0.0f to 1.0f
        }

        return Spec(
            widthDp = safeW,
            heightDp = safeH,
            density = safeDensity,
            isLarge = isLarge,
            widthClass = widthClass,
            heightClass = heightClass,
            layoutVariant = layoutVariant,
            heightScale = heightScale,
            textScale = textScale,
            maxContentWidthDp = maxContentWidthDp,
            effectiveContentWidthDp = effectiveContentWidthDp,
            outerHorizontalInsetDp = outerHorizontalInsetDp,
            containerPadHDp = containerPadHDp,
            containerPadVDp = containerPadVDp,
            sectionGapDp = sectionGapDp,
            heroPadHDp = heroPadHDp,
            heroPadVDp = heroPadVDp,
            countdownPadHDp = countdownPadHDp,
            countdownPadVDp = countdownPadVDp,
            colPadVDp = colPadVDp,
            timePillPadHDp = timePillPadHDp,
            timePillPadVDp = clampedTimePillPadVDp,
            headerTextDp = headerTextDp,
            prayerTitleDp = prayerTitleDp,
            activePrayerTimeDp = activePrayerTimeDp,
            nextLabelDp = nextLabelDp,
            statusBadgeDp = statusBadgeDp,
            countdownTextDp = countdownTextDp,
            countdownPrefixDp = countdownPrefixDp,
            colNameTextDp = colNameTextDp,
            colTimeTextDp = colTimeTextDp,
            headerIconDp = headerIconDp,
            heroIconBoxDp = heroIconBoxDp,
            heroIconDp = heroIconDp,
            stripIconDp = stripIconDp,
            heroWeight = heroWeight,
            stripWeight = stripWeight,
            isNarrow = isNarrow,
            isUltraNarrow = isUltraNarrow,
            useCompactHijri = useCompactHijri,
            hideCalendarIcon = hideCalendarIcon,
            hideLocationIcon = hideLocationIcon,
            hideLargeHeader = hideLargeHeader,
            hideStripIcons = hideStripIcons
        )
    }

    /**
     * Simulates the vertical layout measurement for the proportional widget XML
     * (weighted hero + weighted match_parent prayer strip) to verify that neither
     * clipping on tight cells nor huge empty gaps on tall cells can occur.
     */
    fun estimateVerticalBalance(spec: Spec): VerticalBalance {
        val lineFactor = 1.24f
        val availableInnerHeightDp = (spec.heightDp - 2f * spec.containerPadVDp).coerceAtLeast(0f)

        val headerHeightDp = if (spec.isLarge && spec.hideLargeHeader) {
            0f
        } else {
            max(spec.headerTextDp * lineFactor, spec.headerIconDp) + (if (spec.isLarge) 2f else 3f)
        }

        val stripIconContribution = if (spec.hideStripIcons) 0f else (spec.stripIconDp + 2f)
        val stripContentHeightDp = stripIconContribution +
            (spec.colNameTextDp * lineFactor) +
            (spec.colTimeTextDp * lineFactor) +
            (2f * spec.timePillPadVDp) +
            (2f * spec.colPadVDp) +
            2f

        if (!spec.isLarge) {
            val dividerAndGap = 1f + 2f * spec.sectionGapDp
            val stripAllocated = (availableInnerHeightDp - headerHeightDp - dividerAndGap).coerceAtLeast(0f)
            val totalUsed = headerHeightDp + dividerAndGap + stripContentHeightDp
            val fits = totalUsed <= availableInnerHeightDp + 3f
            val internalSpare = (stripAllocated - stripContentHeightDp).coerceAtLeast(0f)
            return VerticalBalance(
                availableInnerHeightDp = availableInnerHeightDp,
                headerHeightDp = headerHeightDp,
                heroAllocatedHeightDp = 0f,
                stripAllocatedHeightDp = stripAllocated,
                heroContentHeightDp = 0f,
                stripContentHeightDp = stripContentHeightDp,
                unassignedGapDp = 0f,
                spareRatio = if (spec.heightDp > 0) internalSpare / spec.heightDp else 0f,
                fitsCell = fits
            )
        }

        val gapsTotal = (if (spec.hideLargeHeader) 1f else 2f) * spec.sectionGapDp
        val flexPool = (availableInnerHeightDp - headerHeightDp - gapsTotal).coerceAtLeast(0f)
        val totalWeight = (spec.heroWeight + spec.stripWeight).coerceAtLeast(0.01f)

        val heroContentHeightDp = max(
            (spec.nextLabelDp * lineFactor) + (spec.prayerTitleDp * lineFactor) + 2f,
            (spec.countdownPrefixDp * lineFactor) + (spec.countdownTextDp * lineFactor) + (2f * spec.countdownPadVDp) + 2f
        ) + (2f * spec.heroPadVDp)

        val heroAllocated = flexPool * (spec.heroWeight / totalWeight)
        val stripAllocated = flexPool * (spec.stripWeight / totalWeight)

        val unassignedGapDp = max(0f, spec.sectionGapDp - 11f) +
            max(0f, (stripAllocated - stripContentHeightDp) * 0.15f)
        val fits = (headerHeightDp + gapsTotal + heroContentHeightDp + stripContentHeightDp) <=
            (availableInnerHeightDp + 6f)

        return VerticalBalance(
            availableInnerHeightDp = availableInnerHeightDp,
            headerHeightDp = headerHeightDp,
            heroAllocatedHeightDp = heroAllocated,
            stripAllocatedHeightDp = stripAllocated,
            heroContentHeightDp = heroContentHeightDp,
            stripContentHeightDp = stripContentHeightDp,
            unassignedGapDp = unassignedGapDp,
            spareRatio = if (spec.heightDp > 0) unassignedGapDp / spec.heightDp else 0f,
            fitsCell = fits
        )
    }

    private fun classifyWidth(widthDp: Int): SizeClass = when {
        widthDp <= 240 -> SizeClass.XS
        widthDp <= 275 -> SizeClass.S
        widthDp <= 340 -> SizeClass.M
        widthDp <= 420 -> SizeClass.L
        else -> SizeClass.XL
    }

    private fun classifyHeight(heightDp: Int, isLarge: Boolean): SizeClass = if (isLarge) {
        when {
            heightDp <= 104 -> SizeClass.XS
            heightDp <= 134 -> SizeClass.S
            heightDp <= 164 -> SizeClass.M
            heightDp <= 204 -> SizeClass.L
            else -> SizeClass.XL
        }
    } else {
        when {
            heightDp <= 58 -> SizeClass.XS
            heightDp <= 74 -> SizeClass.S
            heightDp <= 92 -> SizeClass.M
            heightDp <= 118 -> SizeClass.L
            else -> SizeClass.XL
        }
    }

    private fun classifyVariant(heightDp: Int, isLarge: Boolean): LayoutVariant = if (isLarge) {
        when {
            heightDp < 126 -> LayoutVariant.COMPACT
            heightDp >= 165 -> LayoutVariant.TALL
            else -> LayoutVariant.STANDARD
        }
    } else {
        when {
            heightDp < 72 -> LayoutVariant.COMPACT
            heightDp >= 96 -> LayoutVariant.TALL
            else -> LayoutVariant.STANDARD
        }
    }

    private fun textDp(baseDp: Float, scale: Float, minDp: Float, maxDp: Float): Float {
        val scaled = baseDp * scale
        val clamped = scaled.coerceIn(max(minDp, MIN_READABLE_TEXT_DP), maxDp)
        return (clamped * 2f).roundToInt() / 2f
    }

    /**
     * Width-aware text auto-fit safeguard (works identically on API 21..35 without
     * triggering the Android wrap_content autoSizeTextType collapse bug).
     *
     * Estimates rendered width using a conservative Arabic glyph advance factor (`0.58 * textSize`)
     * and smoothly shrinks [baseTextDp] down to [MIN_READABLE_TEXT_DP] only when needed.
     */
    fun fitTextDp(
        baseTextDp: Float,
        text: String,
        availableWidthDp: Float,
        minTextDp: Float = MIN_READABLE_TEXT_DP
    ): Float {
        if (!baseTextDp.isFinite() || baseTextDp <= 0f) return MIN_READABLE_TEXT_DP
        val trimmed = text.trim()
        if (trimmed.isEmpty() || !availableWidthDp.isFinite() || availableWidthDp <= 0f) {
            return max(baseTextDp, minTextDp)
        }
        val estimatedWidthDp = trimmed.length * baseTextDp * 0.58f
        if (estimatedWidthDp <= availableWidthDp) {
            return max(baseTextDp, minTextDp)
        }
        val ratio = availableWidthDp / estimatedWidthDp
        val fitted = (baseTextDp * ratio).coerceIn(max(minTextDp, MIN_READABLE_TEXT_DP), baseTextDp)
        return (fitted * 2f).roundToInt() / 2f
    }
}
