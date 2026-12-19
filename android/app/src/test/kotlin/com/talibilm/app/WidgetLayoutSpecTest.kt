package com.talibilm.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WidgetLayoutSpecTest {

    private val widths = listOf(240, 260, 280, 310, 340, 380, 420, 480, 600)
    private val largeHeights = listOf(84, 96, 110, 126, 148, 175, 200, 230, 260)
    private val ribbonHeights = listOf(52, 64, 76, 88, 100, 120, 145)
    private val densities = listOf(1.5f, 2.0f, 2.625f, 3.0f, 3.5f)

    @Test
    fun largeWidget_matrixInvariantsHoldAcrossAllWidthsHeightsAndDensities() {
        for (w in widths) {
            for (h in largeHeights) {
                for (d in densities) {
                    val spec = WidgetLayoutSpec.compute(w, h, d, isLarge = true)
                    assertAllValuesFiniteAndBounded(spec)

                    assertTrue(
                        "Effective width ${spec.effectiveContentWidthDp} exceeded cap ${spec.maxContentWidthDp} for ${w}x${h}",
                        spec.effectiveContentWidthDp <= spec.maxContentWidthDp
                    )
                    if (w > spec.maxContentWidthDp) {
                        assertTrue(
                            "Expected horizontal centering inset for wide slot ${w}x${h}",
                            spec.outerHorizontalInsetDp > 0f
                        )
                    } else {
                        assertEquals(0f, spec.outerHorizontalInsetDp, 0.001f)
                    }

                    val balance = WidgetLayoutSpec.estimateVerticalBalance(spec)
                    assertTrue(
                        "Unassigned gap ${balance.unassignedGapDp}dp too large for large ${w}x${h}",
                        balance.unassignedGapDp <= 18f
                    )
                    assertTrue(
                        "Spare ratio ${balance.spareRatio} too large for large ${w}x${h}",
                        balance.spareRatio <= 0.12f
                    )
                    if (h >= 120) {
                        assertTrue(
                            "Large widget content should fit cleanly in ${w}x${h} (inner=${balance.availableInnerHeightDp})",
                            balance.fitsCell
                        )
                    }
                }
            }
        }
    }

    @Test
    fun ribbonWidget_matrixInvariantsHoldAcrossAllWidthsHeightsAndDensities() {
        for (w in widths) {
            for (h in ribbonHeights) {
                for (d in densities) {
                    val spec = WidgetLayoutSpec.compute(w, h, d, isLarge = false)
                    assertAllValuesFiniteAndBounded(spec)

                    val balance = WidgetLayoutSpec.estimateVerticalBalance(spec)
                    assertEquals(0f, balance.unassignedGapDp, 0.001f)
                    if (h >= 72) {
                        assertTrue(
                            "Ribbon widget content should fit cell for ${w}x${h} " +
                                "(header=${balance.headerHeightDp}, strip=${balance.stripContentHeightDp}, inner=${balance.availableInnerHeightDp})",
                            balance.fitsCell
                        )
                    }
                }
            }
        }
    }

    @Test
    fun displaySizeSmallestWidthOverride_scalesProportionallyWithoutCrushingOrGaps() {
        // Same physical phone under 3 different Android "Display size" / Developer "Smallest width" settings:
        // 1) Display Size = Largest (sw320dp -> widget cell shrinks to ~250x118dp)
        // 2) Display Size = Default (sw411dp -> widget cell is ~320x152dp)
        // 3) Display Size = Small / Custom Smallest Width = 520dp (widget cell grows to ~450x215dp)
        val largestDisplay = WidgetLayoutSpec.compute(widthDp = 250, heightDp = 118, density = 3.5f, isLarge = true)
        val defaultDisplay = WidgetLayoutSpec.compute(widthDp = 320, heightDp = 152, density = 2.75f, isLarge = true)
        val highSwDisplay = WidgetLayoutSpec.compute(widthDp = 450, heightDp = 215, density = 1.95f, isLarge = true)

        // All three maintain consistent physical proportions: text and icons scale monotonically
        assertTrue(largestDisplay.prayerTitleDp < defaultDisplay.prayerTitleDp)
        assertTrue(defaultDisplay.prayerTitleDp < highSwDisplay.prayerTitleDp)
        assertTrue(largestDisplay.stripIconDp < defaultDisplay.stripIconDp)
        assertTrue(defaultDisplay.stripIconDp < highSwDisplay.stripIconDp)

        // High smallest-width phone keeps natural 4x2 aspect ratio -> no artificial side margins
        assertEquals(0f, highSwDisplay.outerHorizontalInsetDp, 0.001f)

        // Check physical pixel sizes stay closely aligned across display sizes (~1.4x scale on highSw)
        val defaultTitlePx = defaultDisplay.prayerTitleDp * defaultDisplay.density
        val highSwTitlePx = highSwDisplay.prayerTitleDp * highSwDisplay.density
        val physicalRatio = highSwTitlePx / defaultTitlePx
        assertTrue(
            "Physical title size should stay close across display sizes (ratio=$physicalRatio)",
            physicalRatio in 0.85f..1.18f
        )

        // None of the three clip or leave a giant gap
        for (spec in listOf(largestDisplay, defaultDisplay, highSwDisplay)) {
            val bal = WidgetLayoutSpec.estimateVerticalBalance(spec)
            assertTrue("Expected content to fit for ${spec.widthDp}x${spec.heightDp}", bal.fitsCell)
            assertTrue("Expected bounded gap for ${spec.widthDp}x${spec.heightDp}", bal.unassignedGapDp <= 12f)
        }
    }

    @Test
    fun wideTabletSlot_capsCardWidthAndCentersCleanly() {
        val wideTablet = WidgetLayoutSpec.compute(widthDp = 640, heightDp = 148, density = 2.0f, isLarge = true)
        assertTrue(wideTablet.effectiveContentWidthDp <= 430)
        assertTrue(wideTablet.outerHorizontalInsetDp >= 100f)
    }

    @Test
    fun tallLargeWidget_scalesUpTypographyIconsAndSelectsTallVariant() {
        val normal = WidgetLayoutSpec.compute(widthDp = 320, heightDp = 148, density = 2.75f, isLarge = true)
        val friendTall = WidgetLayoutSpec.compute(widthDp = 340, heightDp = 195, density = 2.625f, isLarge = true)

        assertEquals(WidgetLayoutSpec.LayoutVariant.STANDARD, normal.layoutVariant)
        assertEquals(WidgetLayoutSpec.LayoutVariant.TALL, friendTall.layoutVariant)
        assertTrue(friendTall.heightScale > normal.heightScale)
        assertTrue(friendTall.prayerTitleDp >= normal.prayerTitleDp)
        assertTrue(friendTall.colNameTextDp >= normal.colNameTextDp)
        assertTrue(friendTall.stripIconDp > normal.stripIconDp)
        assertTrue(friendTall.heroIconDp > normal.heroIconDp)
        assertTrue(friendTall.heroPadVDp > normal.heroPadVDp)
        assertTrue(friendTall.colPadVDp > normal.colPadVDp)

        val balance = WidgetLayoutSpec.estimateVerticalBalance(friendTall)
        assertTrue("Expected hero band >= content height", balance.heroAllocatedHeightDp >= balance.heroContentHeightDp)
        assertTrue("Expected strip band >= content height", balance.stripAllocatedHeightDp >= balance.stripContentHeightDp)
        assertTrue("Expected small spare gap on tall 4x2, got ${balance.unassignedGapDp}", balance.unassignedGapDp <= 12f)
    }

    @Test
    fun compactLargeWidget_selectsCompactVariantAndGuardsEmergencyHeights() {
        val compact = WidgetLayoutSpec.compute(widthDp = 260, heightDp = 112, density = 2.0f, isLarge = true)
        assertEquals(WidgetLayoutSpec.LayoutVariant.COMPACT, compact.layoutVariant)
        assertTrue(compact.isNarrow)
        assertTrue(compact.useCompactHijri)
        assertFalse(compact.hideLargeHeader)
        assertFalse(compact.hideStripIcons)

        val emergency = WidgetLayoutSpec.compute(widthDp = 240, heightDp = 82, density = 2.0f, isLarge = true)
        assertTrue(emergency.isUltraNarrow)
        assertTrue(emergency.hideLargeHeader)
        assertTrue(emergency.hideStripIcons)
        assertTrue(emergency.hideLocationIcon)
        assertTrue(emergency.hideCalendarIcon)
    }

    @Test
    fun resolveDimensionsDp_prefersApi31ReportedSizesAndHandlesOrientation() {
        val reported = listOf(310 to 192, 460 to 118)

        val portrait = WidgetLayoutSpec.resolveDimensionsDp(
            minWidthDp = 250,
            maxWidthDp = 420,
            minHeightDp = 110,
            maxHeightDp = 180,
            reportedSizesDp = reported,
            isLandscape = false,
            isLarge = true
        )
        assertEquals(310 to 192, portrait)

        val landscape = WidgetLayoutSpec.resolveDimensionsDp(
            minWidthDp = 250,
            maxWidthDp = 420,
            minHeightDp = 110,
            maxHeightDp = 180,
            reportedSizesDp = reported,
            isLandscape = true,
            isLarge = true
        )
        assertEquals(460 to 118, landscape)
    }

    @Test
    fun resolveDimensionsDp_fallsBackCleanlyWhenOptionsMissing() {
        val fallbackLarge = WidgetLayoutSpec.resolveDimensionsDp(
            minWidthDp = 0,
            maxWidthDp = 0,
            minHeightDp = 0,
            maxHeightDp = 0,
            reportedSizesDp = emptyList(),
            isLandscape = false,
            isLarge = true
        )
        assertEquals(310 to 148, fallbackLarge)

        val fallbackRibbon = WidgetLayoutSpec.resolveDimensionsDp(
            minWidthDp = 0,
            maxWidthDp = 0,
            minHeightDp = 0,
            maxHeightDp = 0,
            reportedSizesDp = emptyList(),
            isLandscape = false,
            isLarge = false
        )
        assertEquals(310 to 80, fallbackRibbon)
    }

    @Test
    fun invalidAndExtremeInputs_neverProduceNaNOrSubMinimumText() {
        val zero = WidgetLayoutSpec.compute(0, 0, Float.NaN, isLarge = true)
        assertAllValuesFiniteAndBounded(zero)

        val negative = WidgetLayoutSpec.compute(-100, -50, -1f, isLarge = false)
        assertAllValuesFiniteAndBounded(negative)

        val huge = WidgetLayoutSpec.compute(1200, 150, 2.0f, isLarge = true)
        assertAllValuesFiniteAndBounded(huge)
        assertTrue(huge.outerHorizontalInsetDp > 300f)
    }

    @Test
    fun fitTextDp_shrinksLongArabicStringsWithoutDroppingBelowMinReadable() {
        // Short city fits easily -> keeps full base size
        val shortCity = WidgetLayoutSpec.fitTextDp(13.5f, "صفاقس", availableWidthDp = 120f)
        assertEquals(13.5f, shortCity, 0.001f)

        // Very long city on narrow phone shrinks cleanly while staying >= 9.0dp
        val longCity = WidgetLayoutSpec.fitTextDp(13.5f, "المملكة العربية السعودية - مكة المكرمة", availableWidthDp = 95f)
        assertTrue("Long city should shrink below base 13.5dp, got $longCity", longCity < 13.5f)
        assertTrue("Long city must stay >= 9.0dp, got $longCity", longCity >= WidgetLayoutSpec.MIN_READABLE_TEXT_DP)

        // Long Hijri date shrinks on narrow budget without NaN
        val longHijri = WidgetLayoutSpec.fitTextDp(12.0f, "17 جمادى الآخرة 1448 هـ", availableWidthDp = 110f)
        assertTrue(longHijri in WidgetLayoutSpec.MIN_READABLE_TEXT_DP..12.0f)

        // Edge cases
        assertEquals(WidgetLayoutSpec.MIN_READABLE_TEXT_DP, WidgetLayoutSpec.fitTextDp(Float.NaN, "مكة", 100f), 0.001f)
        assertEquals(12.0f, WidgetLayoutSpec.fitTextDp(12.0f, "", 100f), 0.001f)
    }

    @Test
    fun proportionalWeights_sumToOneAndKeepHeroAndStripBalancedAcrossAllLargeVariants() {
        val scenarios = listOf(
            260 to 112, // COMPACT (Largest display size / tight 4x2)
            320 to 148, // STANDARD (Normal phone 4x2)
            340 to 195, // TALL (Tall launcher 4x2)
            450 to 215, // TALL (High Smallest Width sw520dp phone)
            360 to 250  // TALL (User resized widget vertically to 4x3)
        )
        for ((w, h) in scenarios) {
            val spec = WidgetLayoutSpec.compute(w, h, density = 2.625f, isLarge = true)
            assertEquals(1.0f, spec.heroWeight + spec.stripWeight, 0.001f)
            val bal = WidgetLayoutSpec.estimateVerticalBalance(spec)
            assertTrue("Expected hero band to hold content at ${w}x${h}", bal.heroAllocatedHeightDp + 3f >= bal.heroContentHeightDp)
            assertTrue("Expected strip band to hold content at ${w}x${h}", bal.stripAllocatedHeightDp + 3f >= bal.stripContentHeightDp)
            assertTrue("Expected gap <= 15dp at ${w}x${h}, got ${bal.unassignedGapDp}", bal.unassignedGapDp <= 15f)
        }
    }

    private fun assertAllValuesFiniteAndBounded(spec: WidgetLayoutSpec.Spec) {
        val textSizes = listOf(
            spec.headerTextDp,
            spec.prayerTitleDp,
            spec.activePrayerTimeDp,
            spec.nextLabelDp,
            spec.statusBadgeDp,
            spec.countdownTextDp,
            spec.countdownPrefixDp,
            spec.colNameTextDp,
            spec.colTimeTextDp
        )
        for (size in textSizes) {
            assertTrue("Text size must be finite, got $size", size.isFinite())
            assertTrue(
                "Text size $size below min readable ${WidgetLayoutSpec.MIN_READABLE_TEXT_DP}dp " +
                    "for ${spec.widthDp}x${spec.heightDp} isLarge=${spec.isLarge}",
                size >= WidgetLayoutSpec.MIN_READABLE_TEXT_DP
            )
        }

        val scalars = listOf(
            spec.heightScale,
            spec.textScale,
            spec.outerHorizontalInsetDp,
            spec.containerPadHDp,
            spec.containerPadVDp,
            spec.sectionGapDp,
            spec.heroPadHDp,
            spec.heroPadVDp,
            spec.countdownPadHDp,
            spec.countdownPadVDp,
            spec.colPadVDp,
            spec.timePillPadHDp,
            spec.timePillPadVDp,
            spec.headerIconDp,
            spec.heroIconBoxDp,
            spec.heroIconDp,
            spec.stripIconDp
        )
        for (v in scalars) {
            assertTrue("Dimension must be finite and >= 0, got $v", v.isFinite() && v >= 0f)
        }
    }
}
