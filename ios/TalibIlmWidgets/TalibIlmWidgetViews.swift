import SwiftUI
import WidgetKit

// MARK: - Design Tokens (Light & Dark Parity with DESIGN_SYSTEM.md)
struct WidgetPalette {
    let isDark: Bool

    var background: Color {
        isDark
            ? Color(red: 0.078, green: 0.071, blue: 0.063) // #141210
            : Color(red: 0.980, green: 0.973, blue: 0.961) // #FAF8F5
    }

    var surface: Color {
        isDark
            ? Color(red: 0.149, green: 0.133, blue: 0.114) // #26221D
            : Color(red: 0.941, green: 0.925, blue: 0.882) // #F0ECE1
    }

    var textPrimary: Color {
        isDark
            ? Color(red: 0.980, green: 0.973, blue: 0.961) // #FAF8F5
            : Color(red: 0.110, green: 0.106, blue: 0.094) // #1C1B18
    }

    var textSecondary: Color {
        isDark
            ? Color(red: 0.710, green: 0.678, blue: 0.635) // #B5ADA2
            : Color(red: 0.369, green: 0.345, blue: 0.314) // #5E5850
    }

    var textMuted: Color {
        isDark
            ? Color(red: 0.608, green: 0.576, blue: 0.533) // #9B9388
            : Color(red: 0.471, green: 0.443, blue: 0.408) // #787168
    }

    var accent: Color {
        isDark
            ? Color(red: 0.831, green: 0.686, blue: 0.216) // #D4AF37
            : Color(red: 0.541, green: 0.427, blue: 0.122) // #8A6D1F
    }

    var divider: Color {
        isDark
            ? Color(red: 0.243, green: 0.220, blue: 0.188) // #3E3830
            : Color(red: 0.110, green: 0.106, blue: 0.094).opacity(0.10)
    }

    func prayerAccent(for key: String, isJumua: Bool = false) -> Color {
        switch key {
        case "fajr":
            return isDark
                ? Color(red: 0.831, green: 0.541, blue: 0.612) // #D48A9C
                : Color(red: 0.659, green: 0.329, blue: 0.408) // #A85468
        case "dhuhr":
            if isJumua {
                return isDark
                    ? Color(red: 0.322, green: 0.718, blue: 0.533) // #52B788
                    : Color(red: 0.118, green: 0.420, blue: 0.294) // #1E6B4B
            }
            return isDark
                ? Color(red: 0.914, green: 0.769, blue: 0.416) // #E9C46A
                : Color(red: 0.541, green: 0.427, blue: 0.122) // #8A6D1F
        case "asr":
            return isDark
                ? Color(red: 0.910, green: 0.573, blue: 0.290) // #E8924A
                : Color(red: 0.722, green: 0.365, blue: 0.098) // #B85D19
        case "maghrib":
            return isDark
                ? Color(red: 0.878, green: 0.478, blue: 0.373) // #E07A5F
                : Color(red: 0.651, green: 0.227, blue: 0.314) // #A63A50
        case "isha":
            return isDark
                ? Color(red: 0.561, green: 0.659, blue: 0.855) // #8FA8DA
                : Color(red: 0.231, green: 0.322, blue: 0.518) // #3B5284
        default:
            return accent
        }
    }

    func pillTextColor(for key: String, isJumua: Bool = false) -> Color {
        if !isDark { return .white }
        // In dark mode, bright gold/amber/emerald pills use dark ink for ≥7:1 contrast
        return Color(red: 0.078, green: 0.078, blue: 0.094) // #141418
    }

    static func prayerSymbol(for key: String) -> String {
        switch key {
        case "fajr": return "sunrise.fill"
        case "dhuhr": return "sun.max.fill"
        case "asr": return "sun.min.fill"
        case "maghrib": return "sunset.fill"
        case "isha": return "moon.stars.fill"
        default: return "sun.max.fill"
        }
    }
}

// MARK: - iOS 16+ Tinted / Accented & iOS 17+ Container Background Compatibility
extension View {
    @ViewBuilder
    func widgetBackground(_ color: Color) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                color
            }
        } else {
            self.background(color)
        }
    }

    @ViewBuilder
    func widgetAccentableIfAvailable() -> some View {
        if #available(iOSApplicationExtension 16.0, *) {
            self.widgetAccentable()
        } else {
            self
        }
    }
}

// MARK: - Entry View Router (Medium & Large Only)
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

// MARK: - Shared Prayer Column Item (Used in Medium & Large)
private struct PrayerColumnModel: Identifiable {
    let id: String
    let name: String
    let time: String
    let symbol: String
}

private func orderedColumns(for entry: PrayerEntry) -> [PrayerColumnModel] {
    // Physical Left-to-Right order = Arabic Right-to-Left reading order (Fajr on right, Isha on left)
    let dhuhrName = entry.isJumua ? "الجمعة" : "الظهر"
    return [
        PrayerColumnModel(id: "isha", name: "العشاء", time: entry.ishaTime, symbol: "moon.stars.fill"),
        PrayerColumnModel(id: "maghrib", name: "المغرب", time: entry.maghribTime, symbol: "sunset.fill"),
        PrayerColumnModel(id: "asr", name: "العصر", time: entry.asrTime, symbol: "sun.min.fill"),
        PrayerColumnModel(id: "dhuhr", name: dhuhrName, time: entry.dhuhrTime, symbol: "sun.max.fill"),
        PrayerColumnModel(id: "fajr", name: "الفجر", time: entry.fajrTime, symbol: "sunrise.fill")
    ]
}

// MARK: - 1. Medium Widget (.systemMedium — 4x2 Ribbon)
struct MediumPrayerWidgetView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette

    var body: some View {
        let heroAccent = palette.prayerAccent(for: entry.activePrayerKey, isJumua: entry.isJumua)
        let heroSymbol = WidgetPalette.prayerSymbol(for: entry.activePrayerKey)
        let columns = orderedColumns(for: entry)

        GeometryReader { geo in
            let isNarrow = geo.size.width < 312
            let isTightHeight = geo.size.height < 146

            VStack(spacing: isTightHeight ? 6 : 8) {
                // Top Bar: Left = Hijri Date + Calendar Icon | Right = Countdown Badge + Next Prayer Title + Icon
                HStack(alignment: .center, spacing: isNarrow ? 4 : 6) {
                    HStack(spacing: 4) {
                        Text(entry.hijriDate)
                            .font(.system(size: isNarrow ? 11.5 : 13, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)

                        Image(systemName: "calendar")
                            .font(.system(size: isNarrow ? 11 : 12, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                    }
                    .layoutPriority(0)

                    Spacer(minLength: 3)

                    HStack(spacing: isNarrow ? 4 : 6) {
                        CountdownBadgeView(
                            entry: entry,
                            palette: palette,
                            accent: heroAccent,
                            fontSize: isNarrow ? 11 : 12,
                            compact: isNarrow
                        )

                        Text(entry.heroTitle)
                            .font(.system(size: isNarrow ? 13.5 : 15, weight: .bold))
                            .foregroundColor(heroAccent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            .widgetAccentableIfAvailable()

                        Image(systemName: heroSymbol)
                            .font(.system(size: isNarrow ? 12.5 : 14, weight: .semibold))
                            .foregroundColor(heroAccent)
                            .widgetAccentableIfAvailable()
                    }
                    .layoutPriority(1)
                }

                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)

                // 5-Prayer Strip (Physical Left-to-Right: Isha -> Maghrib -> Asr -> Dhuhr -> Fajr)
                HStack(spacing: isNarrow ? 2 : 4) {
                    ForEach(columns) { col in
                        let isActive = col.id == entry.activePrayerKey
                        let colAccent = palette.prayerAccent(for: col.id, isJumua: entry.isJumua)

                        VStack(spacing: isTightHeight ? 2.5 : 4) {
                            Image(systemName: col.symbol)
                                .font(.system(size: isActive ? (isNarrow ? 13.5 : 15) : (isNarrow ? 12 : 13), weight: .semibold))
                                .foregroundColor(colAccent.opacity(isActive ? 1.0 : 0.85))
                                .frame(height: isTightHeight ? 14 : 16)

                            Text(col.name)
                                .font(.system(size: isNarrow ? 11.5 : 13, weight: .bold))
                                .foregroundColor(isActive ? colAccent : palette.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            Text(col.time)
                                .font(.system(size: isNarrow ? 11 : 12, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(
                                    isActive
                                        ? palette.pillTextColor(for: col.id, isJumua: entry.isJumua)
                                        : palette.textPrimary
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .padding(.horizontal, isNarrow ? 4 : 7)
                                .padding(.vertical, isTightHeight ? 2 : 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isActive ? colAccent : Color.clear)
                                )
                                .widgetAccentableIfAvailable()
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isTightHeight ? 2.5 : 4)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(isActive ? colAccent.opacity(palette.isDark ? 0.10 : 0.08) : Color.clear)
                        )
                    }
                }
            }
            .padding(.horizontal, isNarrow ? 10 : 14)
            .padding(.vertical, isTightHeight ? 8 : 10)
            .frame(width: geo.size.width, height: geo.size.height, alignment: .center)
            .background(palette.background)
        }
    }
}

// MARK: - 2. Large / Max Widget (.systemLarge — 4x4 Dashboard)
struct LargePrayerWidgetView: View {
    let entry: PrayerEntry
    let palette: WidgetPalette

    var body: some View {
        let heroAccent = palette.prayerAccent(for: entry.activePrayerKey, isJumua: entry.isJumua)
        let heroSymbol = WidgetPalette.prayerSymbol(for: entry.activePrayerKey)
        let columns = orderedColumns(for: entry)

        GeometryReader { geo in
            let isNarrow = geo.size.width < 318
            let isCompactHeight = geo.size.height < 330

            VStack(spacing: isCompactHeight ? 8 : 12) {
                // 1. Header Bar: Left = Hijri Date | Right = Location Name
                HStack(alignment: .center, spacing: 6) {
                    HStack(spacing: 4) {
                        Text(entry.hijriDate)
                            .font(.system(size: isNarrow ? 11.5 : 13, weight: .bold))
                            .foregroundColor(palette.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)

                        Image(systemName: "calendar")
                            .font(.system(size: isNarrow ? 11 : 12, weight: .semibold))
                            .foregroundColor(palette.accent)
                            .widgetAccentableIfAvailable()
                    }

                    Spacer(minLength: 6)

                    HStack(spacing: 4) {
                        Text(entry.locationName)
                            .font(.system(size: isNarrow ? 11.5 : 13, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Image(systemName: "location.fill")
                            .font(.system(size: isNarrow ? 10 : 11, weight: .semibold))
                            .foregroundColor(palette.accent)
                            .widgetAccentableIfAvailable()
                    }
                }

                // 2. Hero Card (Next Prayer + Live Countdown Box)
                HStack(alignment: .center, spacing: isNarrow ? 6 : 8) {
                    // Left: Dedicated Next Prayer Time Left Box
                    VStack(alignment: .center, spacing: 3) {
                        Text(
                            entry.isCallToPrayer
                                ? "الحالة"
                                : (entry.heroStatusText == "الإقامة" ? "الإقامة بعد" : "الوقت المتبقي")
                        )
                        .font(.system(size: isNarrow ? 9.5 : 10.5, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                        if let targetDate = entry.heroTargetDate, !entry.isCallToPrayer {
                            Text(targetDate, style: .timer)
                                .font(.system(size: isNarrow ? 14 : 16, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(palette.textPrimary)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .frame(minWidth: 52, idealWidth: isNarrow ? 60 : 72, maxWidth: 84, alignment: .center)
                        } else {
                            Text(entry.heroStatusText.isEmpty ? "الآن" : entry.heroStatusText)
                                .font(.system(size: isNarrow ? 13.5 : 15, weight: .bold))
                                .foregroundColor(heroAccent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                    }
                    .padding(.horizontal, isNarrow ? 8 : 10)
                    .padding(.vertical, isCompactHeight ? 6 : 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.background.opacity(palette.isDark ? 0.65 : 0.85))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .stroke(palette.divider, lineWidth: 1)
                            )
                    )

                    Spacer(minLength: 4)

                    // Right: Prayer Title + Adhan Time + Celestial Icon Badge
                    HStack(spacing: isNarrow ? 7 : 10) {
                        VStack(alignment: .trailing, spacing: isCompactHeight ? 2 : 3) {
                            Text("الصلاة القادمة")
                                .font(.system(size: isNarrow ? 10 : 11, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                                .lineLimit(1)

                            Text(entry.heroTitle)
                                .font(.system(size: isNarrow ? 17 : 20, weight: .bold))
                                .foregroundColor(heroAccent)
                                .lineLimit(1)
                                .minimumScaleFactor(0.65)
                                .widgetAccentableIfAvailable()

                            HStack(spacing: 4) {
                                Text(entry.activePrayerTimePeriod)
                                    .font(.system(size: isNarrow ? 11 : 12, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)

                                Text("موعد الأذان")
                                    .font(.system(size: isNarrow ? 11 : 12, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }

                        ZStack {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(heroAccent.opacity(palette.isDark ? 0.18 : 0.14))
                                .frame(width: isCompactHeight ? 36 : 42, height: isCompactHeight ? 36 : 42)

                            Image(systemName: heroSymbol)
                                .font(.system(size: isCompactHeight ? 17 : 20, weight: .semibold))
                                .foregroundColor(heroAccent)
                                .widgetAccentableIfAvailable()
                        }
                    }
                }
                .padding(.horizontal, isNarrow ? 10 : 14)
                .padding(.vertical, isCompactHeight ? 9 : 12)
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
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(palette.textMuted)

                    Spacer()

                    Text("مواقيت اليوم")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                }
                .padding(.horizontal, 2)

                // 4. 5-Prayer Columns Grid (Physical Left-to-Right: Isha -> Maghrib -> Asr -> Dhuhr -> Fajr)
                HStack(spacing: isNarrow ? 4 : 6) {
                    ForEach(columns) { col in
                        let isActive = col.id == entry.activePrayerKey
                        let colAccent = palette.prayerAccent(for: col.id, isJumua: entry.isJumua)

                        VStack(spacing: isCompactHeight ? 5 : 8) {
                            Image(systemName: col.symbol)
                                .font(.system(size: isActive ? 18 : 16, weight: .semibold))
                                .foregroundColor(colAccent)
                                .frame(height: 20)

                            Text(col.name)
                                .font(.system(size: isNarrow ? 11.5 : 13, weight: .bold))
                                .foregroundColor(isActive ? colAccent : palette.textSecondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)

                            Text(col.time)
                                .font(.system(size: isNarrow ? 11 : 12, weight: .bold, design: .rounded).monospacedDigit())
                                .foregroundColor(
                                    isActive
                                        ? palette.pillTextColor(for: col.id, isJumua: entry.isJumua)
                                        : palette.textPrimary
                                )
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                                .padding(.horizontal, isNarrow ? 4 : 7)
                                .padding(.vertical, isCompactHeight ? 3 : 4)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(isActive ? colAccent : Color.clear)
                                )
                                .widgetAccentableIfAvailable()
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .padding(.vertical, isCompactHeight ? 6 : 8)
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
            .padding(isCompactHeight ? 12 : 16)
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
