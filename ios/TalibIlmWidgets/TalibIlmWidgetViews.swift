import SwiftUI
import WidgetKit

// MARK: - Entry View Router (Small, Medium & Large)
struct TalibIlmWidgetEntryView: View {
    var entry: Provider.Entry
    @Environment(\.widgetFamily) var family
    @Environment(\.colorScheme) var colorScheme

    private var effectiveIsDark: Bool {
        switch entry.themePreference {
        case "dark": return true
        case "light": return false
        default: return colorScheme == .dark
        }
    }

    private var palette: WidgetPalette {
        WidgetPalette(isDark: effectiveIsDark)
    }

    var body: some View {
        ZStack {
            palette.background
                .ignoresSafeArea()

            Group {
                switch family {
                case .systemSmall:
                    SmallPrayerWidgetView(entry: entry, palette: palette)
                case .systemLarge:
                    LargePrayerWidgetView(entry: entry, palette: palette)
                default:
                    MediumPrayerWidgetView(entry: entry, palette: palette)
                }
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .environment(\.colorScheme, effectiveIsDark ? .dark : .light)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .widgetBackground(palette.background)
    }
}

// MARK: - 1. Small Widget (.systemSmall — 2x2 Next Prayer & Live Countdown)
struct SmallPrayerWidgetView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette

    var body: some View {
        let heroAccent = palette.prayerAccent(for: entry.activePrayerKey, isJumua: entry.isJumua)
        let heroSymbol = WidgetPalette.prayerSymbol(for: entry.activePrayerKey)

        GeometryReader { geo in
            let m = WidgetMetrics(size: geo.size, family: .systemSmall)
            let iconBoxSize = m.scaled(30, min: 24, max: 36)

            VStack(alignment: .trailing, spacing: m.sectionSpacing) {
                // Top Row: Hijri Date (left) + Prayer Icon Badge (right)
                HStack(alignment: .center, spacing: 4) {
                    Text(entry.hijriDate)
                        .font(.system(size: m.scaled(10.5, min: 9, max: 13), weight: .bold))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)

                    Spacer(minLength: 4)

                    ZStack {
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(heroAccent.opacity(palette.isDark ? 0.18 : 0.14))
                            .frame(width: iconBoxSize, height: iconBoxSize)

                        Image(systemName: heroSymbol)
                            .font(.system(size: m.scaled(14.5, min: 11.5, max: 18), weight: .semibold))
                            .foregroundColor(heroAccent)
                            .widgetAccentableIfAvailable()
                    }
                }

                Spacer(minLength: 0)

                // Center: Phase Caption + Prayer Name + Prayer Time
                VStack(alignment: .trailing, spacing: m.vertical(2.5, min: 1.5, max: 4)) {
                    Text(heroPhaseCaption(for: entry))
                        .font(.system(size: m.scaled(10, min: 9, max: 12), weight: .semibold))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Text(entry.heroTitle)
                        .font(.system(size: m.smallHeroTitleSize, weight: .bold))
                        .foregroundColor(heroAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .widgetAccentableIfAvailable()

                    HStack(spacing: 4) {
                        Text(entry.activePrayerTimePeriod)
                            .font(.system(size: m.scaled(11.5, min: 9.5, max: 14), weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Spacer(minLength: 2)

                        HStack(spacing: 2) {
                            Text(entry.locationName)
                                .font(.system(size: m.scaled(10, min: 9, max: 12), weight: .semibold))
                                .foregroundColor(palette.textMuted)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)

                            Image(systemName: "location.fill")
                                .font(.system(size: m.scaled(8.5, min: 7.5, max: 10.5), weight: .semibold))
                                .foregroundColor(palette.accent)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 0)

                // Bottom Pill: Live Countdown Timer or Active Phase Status
                HStack(spacing: 4) {
                    if let targetDate = entry.heroTargetDate, !entry.isCallToPrayer {
                        Text(targetDate, style: .timer)
                            .font(.system(size: m.scaled(13, min: 10.5, max: 16), weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(entry.heroStatusText.isEmpty ? "بعد" : entry.heroStatusText)
                            .font(.system(size: m.scaled(10, min: 9, max: 12), weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    } else {
                        Text(entry.heroStatusText.isEmpty ? "الآن" : entry.heroStatusText)
                            .font(.system(size: m.scaled(12.5, min: 10, max: 15), weight: .bold))
                            .foregroundColor(palette.pillTextColor(for: entry.activePrayerKey, isJumua: entry.isJumua))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                }
                .padding(.horizontal, m.scaled(9, min: 7, max: 12))
                .padding(.vertical, m.vertical(5.5, min: 4, max: 8))
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(entry.isCallToPrayer ? heroAccent : palette.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(entry.isCallToPrayer ? Color.clear : palette.divider, lineWidth: 1)
                        )
                )
                .widgetAccentableIfAvailable()
            }
            .padding(.horizontal, m.horizontalPadding)
            .padding(.vertical, m.verticalPadding)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            .background(palette.background)
        }
    }
}

// MARK: - 2. Medium Widget (.systemMedium — 4x2 Proportional Ribbon)
struct MediumPrayerWidgetView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette

    var body: some View {
        let heroAccent = palette.prayerAccent(for: entry.activePrayerKey, isJumua: entry.isJumua)
        let heroSymbol = WidgetPalette.prayerSymbol(for: entry.activePrayerKey)
        let columns = orderedColumns(for: entry)

        GeometryReader { geo in
            let m = WidgetMetrics(size: geo.size, family: .systemMedium)

            VStack(spacing: m.sectionSpacing) {
                // Top Bar with ViewThatFits safety across iPhone SE / Display Zoom / Pro Max / iPad
                ViewThatFits(in: .horizontal) {
                    mediumHeaderRow(metrics: m, heroAccent: heroAccent, heroSymbol: heroSymbol, showCalendarIcon: true)
                    mediumHeaderRow(metrics: m, heroAccent: heroAccent, heroSymbol: heroSymbol, showCalendarIcon: false)
                }

                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)

                // 5-Prayer Proportional Strip (columns stretch to fill remaining height evenly)
                HStack(spacing: m.stripColumnSpacing) {
                    ForEach(columns) { col in
                        let isActive = col.id == entry.activePrayerKey
                        let colAccent = palette.prayerAccent(for: col.id, isJumua: entry.isJumua)

                        VStack(spacing: m.vertical(3.5, min: 2, max: 6)) {
                            Image(systemName: col.symbol)
                                .font(.system(
                                    size: isActive ? m.stripActiveIconSize : m.stripInactiveIconSize,
                                    weight: .semibold
                                ))
                                .foregroundColor(colAccent.opacity(isActive ? 1.0 : 0.85))
                                .frame(height: m.stripIconFrameHeight)

                            Text(col.name)
                                .font(.system(size: m.stripNameFontSize, weight: .bold))
                                .foregroundColor(isActive ? colAccent : palette.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)

                            Text(col.time)
                                .font(.system(size: m.stripTimeFontSize, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(
                                    isActive
                                        ? palette.pillTextColor(for: col.id, isJumua: entry.isJumua)
                                        : palette.textPrimary
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                                .padding(.horizontal, m.scaled(6, min: 3.5, max: 8.5))
                                .padding(.vertical, m.vertical(2.5, min: 1.5, max: 4))
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isActive ? colAccent : Color.clear)
                                )
                                .widgetAccentableIfAvailable()
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.vertical, m.vertical(3.5, min: 2, max: 6))
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isActive ? colAccent.opacity(palette.isDark ? 0.12 : 0.09) : Color.clear)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(isActive ? colAccent.opacity(0.35) : Color.clear, lineWidth: 1)
                                )
                        )
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, m.horizontalPadding)
            .padding(.vertical, m.verticalPadding)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            .background(palette.background)
        }
    }

    private func mediumHeaderRow(
        metrics m: WidgetMetrics,
        heroAccent: Color,
        heroSymbol: String,
        showCalendarIcon: Bool
    ) -> some View {
        HStack(alignment: .center, spacing: m.scaled(5, min: 3, max: 7)) {
            HStack(spacing: 4) {
                Text(entry.hijriDate)
                    .font(.system(size: m.headerFontSize, weight: .bold))
                    .foregroundColor(palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)

                if showCalendarIcon {
                    Image(systemName: "calendar")
                        .font(.system(size: m.headerIconSize, weight: .semibold))
                        .foregroundColor(palette.textSecondary)
                }
            }
            .layoutPriority(0)

            Spacer(minLength: 3)

            HStack(spacing: m.scaled(5, min: 3, max: 7)) {
                CountdownBadgeView(
                    entry: entry,
                    palette: palette,
                    accent: heroAccent,
                    fontSize: m.scaled(11.5, min: 9.5, max: 14),
                    compact: m.isCompactWidth
                )

                Text(entry.heroTitle)
                    .font(.system(size: m.mediumHeroTitleSize, weight: .bold))
                    .foregroundColor(heroAccent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .widgetAccentableIfAvailable()

                Image(systemName: heroSymbol)
                    .font(.system(size: m.scaled(13.5, min: 11, max: 16), weight: .semibold))
                    .foregroundColor(heroAccent)
                    .widgetAccentableIfAvailable()
            }
            .layoutPriority(1)
        }
    }
}

// MARK: - 3. Large / Max Widget (.systemLarge — 4x4 Proportional Dashboard)
struct LargePrayerWidgetView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette

    var body: some View {
        let heroAccent = palette.prayerAccent(for: entry.activePrayerKey, isJumua: entry.isJumua)
        let heroSymbol = WidgetPalette.prayerSymbol(for: entry.activePrayerKey)
        let columns = orderedColumns(for: entry)

        GeometryReader { geo in
            let m = WidgetMetrics(size: geo.size, family: .systemLarge)

            VStack(spacing: m.sectionSpacing) {
                // 1. Header Bar: Left = Hijri Date | Right = Location Name
                HStack(alignment: .center, spacing: 6) {
                    HStack(spacing: 4) {
                        Text(entry.hijriDate)
                            .font(.system(size: m.headerFontSize, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)

                        Image(systemName: "calendar")
                            .font(.system(size: m.headerIconSize, weight: .semibold))
                            .foregroundColor(palette.accent)
                            .widgetAccentableIfAvailable()
                    }

                    Spacer(minLength: 6)

                    HStack(spacing: 4) {
                        Text(entry.locationName)
                            .font(.system(size: m.headerFontSize, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)

                        Image(systemName: "location.fill")
                            .font(.system(size: m.scaled(10.5, min: 9, max: 13), weight: .semibold))
                            .foregroundColor(palette.accent)
                            .widgetAccentableIfAvailable()
                    }
                }

                // 2. Hero Card (Next Prayer + Live Countdown Box)
                HStack(alignment: .center, spacing: m.scaled(7, min: 5, max: 10)) {
                    // Left: Dedicated Countdown / Active Phase Box
                    VStack(alignment: .center, spacing: m.vertical(3, min: 2, max: 5)) {
                        Text(heroCountdownCaption(for: entry))
                            .font(.system(size: m.scaled(10, min: 9, max: 12.5), weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        if let targetDate = entry.heroTargetDate, !entry.isCallToPrayer {
                            Text(targetDate, style: .timer)
                                .font(.system(size: m.scaled(15.5, min: 12.5, max: 19), weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(palette.textPrimary)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .frame(
                                    minWidth: m.scaled(52, min: 44, max: 66),
                                    idealWidth: m.scaled(68, min: 56, max: 86),
                                    maxWidth: m.scaled(86, min: 70, max: 104),
                                    alignment: .center
                                )
                        } else {
                            Text(entry.heroStatusText.isEmpty ? "الآن" : entry.heroStatusText)
                                .font(.system(size: m.scaled(14.5, min: 12, max: 17.5), weight: .bold))
                                .foregroundColor(heroAccent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .padding(.horizontal, m.scaled(9.5, min: 7, max: 13))
                    .padding(.vertical, m.vertical(7.5, min: 5, max: 11))
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.background.opacity(palette.isDark ? 0.65 : 0.85))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(palette.divider, lineWidth: 1)
                            )
                    )

                    Spacer(minLength: 4)

                    // Right: Phase Caption + Prayer Title + Adhan Time + Icon Badge
                    HStack(spacing: m.scaled(9, min: 6, max: 12)) {
                        VStack(alignment: .trailing, spacing: m.vertical(2.5, min: 1.5, max: 4)) {
                            Text(heroPhaseCaption(for: entry))
                                .font(.system(size: m.scaled(10.5, min: 9, max: 13), weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                                .lineLimit(1)

                            Text(entry.heroTitle)
                                .font(.system(size: m.largeHeroTitleSize, weight: .bold))
                                .foregroundColor(heroAccent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .widgetAccentableIfAvailable()

                            HStack(spacing: 4) {
                                Text(entry.activePrayerTimePeriod)
                                    .font(.system(size: m.scaled(11.5, min: 9.5, max: 14), weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)

                                Text("موعد الأذان")
                                    .font(.system(size: m.scaled(11.5, min: 9.5, max: 14), weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }

                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(heroAccent.opacity(palette.isDark ? 0.18 : 0.14))
                                .frame(width: m.heroIconBoxSize, height: m.heroIconBoxSize)

                            Image(systemName: heroSymbol)
                                .font(.system(size: m.heroIconSize, weight: .semibold))
                                .foregroundColor(heroAccent)
                                .widgetAccentableIfAvailable()
                        }
                    }
                }
                .padding(.horizontal, m.scaled(13, min: 9, max: 17))
                .padding(.vertical, m.vertical(11, min: 8, max: 15))
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.surface)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(heroAccent.opacity(0.22), lineWidth: 1)
                        )
                )

                // 3. Section Header
                HStack {
                    Text("الصلوات الخمس")
                        .font(.system(size: m.scaled(11, min: 9.5, max: 13), weight: .semibold))
                        .foregroundColor(palette.textMuted)

                    Spacer()

                    Text("مواقيت اليوم")
                        .font(.system(size: m.scaled(12, min: 10, max: 14.5), weight: .bold))
                        .foregroundColor(palette.textSecondary)
                }
                .padding(.horizontal, 2)

                // 4. 5-Prayer Columns Grid (Stretches evenly to absorb all remaining height)
                HStack(spacing: m.stripColumnSpacing) {
                    ForEach(columns) { col in
                        let isActive = col.id == entry.activePrayerKey
                        let colAccent = palette.prayerAccent(for: col.id, isJumua: entry.isJumua)

                        VStack(spacing: m.vertical(7, min: 4, max: 11)) {
                            Image(systemName: col.symbol)
                                .font(.system(
                                    size: isActive ? m.stripActiveIconSize : m.stripInactiveIconSize,
                                    weight: .semibold
                                ))
                                .foregroundColor(colAccent)
                                .frame(height: m.stripIconFrameHeight)

                            Text(col.name)
                                .font(.system(size: m.stripNameFontSize, weight: .bold))
                                .foregroundColor(isActive ? colAccent : palette.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)

                            Text(col.time)
                                .font(.system(size: m.stripTimeFontSize, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(
                                    isActive
                                        ? palette.pillTextColor(for: col.id, isJumua: entry.isJumua)
                                        : palette.textPrimary
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.68)
                                .padding(.horizontal, m.scaled(6.5, min: 3.5, max: 9))
                                .padding(.vertical, m.vertical(3.5, min: 2, max: 5.5))
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isActive ? colAccent : Color.clear)
                                )
                                .widgetAccentableIfAvailable()
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.vertical, m.vertical(7, min: 4.5, max: 11))
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(isActive ? colAccent.opacity(palette.isDark ? 0.14 : 0.10) : palette.surface)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(isActive ? colAccent.opacity(0.45) : palette.divider, lineWidth: 1)
                                )
                        )
                    }
                }
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, m.horizontalPadding)
            .padding(.vertical, m.verticalPadding)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            .background(palette.background)
        }
    }
}

// MARK: - Live Countdown Badge Component
private struct CountdownBadgeView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette
    let accent: Color
    let fontSize: CGFloat
    var compact: Bool = false

    var body: some View {
        HStack(spacing: compact ? 3 : 4) {
            if let targetDate = entry.heroTargetDate, !entry.isCallToPrayer {
                Text(targetDate, style: .timer)
                    .font(.system(size: fontSize, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.trailing)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .frame(minWidth: fontSize * 3.5, idealWidth: fontSize * 4.7, maxWidth: fontSize * 5.2, alignment: .trailing)

                Text(entry.heroStatusText.isEmpty ? "بعد" : entry.heroStatusText)
                    .font(.system(size: max(fontSize - 1, 9.5), weight: .bold))
                    .foregroundColor(palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text(entry.heroStatusText.isEmpty ? "الآن" : entry.heroStatusText)
                    .font(.system(size: fontSize, weight: .bold))
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(.horizontal, compact ? 6 : 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(palette.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(palette.divider, lineWidth: 1)
                )
        )
    }
}

#if DEBUG
struct TalibIlmWidgets_Previews: PreviewProvider {
    static let sampleLight = PrayerEntry(
        date: Date(),
        hijriDate: "10 رجب",
        locationName: "مكة المكرمة",
        heroTitle: "صلاة الظهر",
        heroTargetDate: Date().addingTimeInterval(2 * 3600 + 14 * 60),
        heroStatusText: "بعد",
        isCallToPrayer: false,
        activePrayerKey: "dhuhr",
        activePrayerTimePeriod: "12:20 م",
        isJumua: false,
        fajrTime: "05:49",
        dhuhrTime: "12:20",
        asrTime: "02:52",
        maghribTime: "05:12",
        ishaTime: "06:41",
        themePreference: "light",
        isDarkFallback: false
    )

    static let sampleDarkIqama = PrayerEntry(
        date: Date(),
        hijriDate: "10 رجب",
        locationName: "صفاقس",
        heroTitle: "صلاة الجمعة",
        heroTargetDate: Date().addingTimeInterval(15 * 60),
        heroStatusText: "الإقامة",
        isCallToPrayer: false,
        activePrayerKey: "dhuhr",
        activePrayerTimePeriod: "12:20 م",
        isJumua: true,
        fajrTime: "05:49",
        dhuhrTime: "12:20",
        asrTime: "02:52",
        maghribTime: "05:12",
        ishaTime: "06:41",
        themePreference: "dark",
        isDarkFallback: true
    )

    static var previews: some View {
        Group {
            TalibIlmWidgetEntryView(entry: sampleLight)
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Small — Light")

            TalibIlmWidgetEntryView(entry: sampleDarkIqama)
                .previewContext(WidgetPreviewContext(family: .systemSmall))
                .previewDisplayName("Small — Dark Jumua Iqama")

            TalibIlmWidgetEntryView(entry: sampleLight)
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Medium — Light")

            TalibIlmWidgetEntryView(entry: sampleDarkIqama)
                .previewContext(WidgetPreviewContext(family: .systemMedium))
                .previewDisplayName("Medium — Dark")

            TalibIlmWidgetEntryView(entry: sampleLight)
                .previewContext(WidgetPreviewContext(family: .systemLarge))
                .previewDisplayName("Large — Light")

            TalibIlmWidgetEntryView(entry: sampleDarkIqama)
                .previewContext(WidgetPreviewContext(family: .systemLarge))
                .previewDisplayName("Large — Dark")
        }
    }
}
#endif
