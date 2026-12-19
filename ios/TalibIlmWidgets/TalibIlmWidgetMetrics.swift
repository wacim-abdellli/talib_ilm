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

// MARK: - Responsive Geometry Metrics (Mirrors Android WidgetLayoutSpec)
struct WidgetMetrics {
    let size: CGSize
    let family: WidgetFamily
    let scale: CGFloat
    let heightScale: CGFloat
    let isCompactWidth: Bool
    let isCompactHeight: Bool

    init(size: CGSize, family: WidgetFamily) {
        self.size = size
        self.family = family

        let refW: CGFloat
        let refH: CGFloat
        switch family {
        case .systemSmall:
            refW = 158
            refH = 158
        case .systemLarge:
            refW = 338
            refH = 354
        default:
            refW = 338
            refH = 158
        }

        let wRatio = size.width > 0 ? size.width / refW : 1.0
        let hRatio = size.height > 0 ? size.height / refH : 1.0
        self.heightScale = min(max(hRatio, 0.80), 1.28)
        self.scale = min(max(min(wRatio, hRatio), 0.78), 1.26)
        self.isCompactWidth = wRatio < 0.93
        self.isCompactHeight = hRatio < 0.93
    }

    func scaled(_ base: CGFloat, min minVal: CGFloat = 9.0, max maxVal: CGFloat = 48.0) -> CGFloat {
        min(max(base * scale, minVal), maxVal)
    }

    func vertical(_ base: CGFloat, min minVal: CGFloat = 2.0, max maxVal: CGFloat = 32.0) -> CGFloat {
        min(max(base * heightScale, minVal), maxVal)
    }

    var horizontalPadding: CGFloat {
        switch family {
        case .systemSmall: return scaled(12, min: 9, max: 16)
        case .systemLarge: return scaled(15, min: 11, max: 20)
        default: return scaled(13, min: 9, max: 18)
        }
    }

    var verticalPadding: CGFloat {
        switch family {
        case .systemSmall: return vertical(11, min: 8, max: 16)
        case .systemLarge: return vertical(14, min: 10, max: 20)
        default: return vertical(9, min: 7, max: 14)
        }
    }

    var sectionSpacing: CGFloat {
        switch family {
        case .systemSmall: return vertical(6, min: 4, max: 10)
        case .systemLarge: return vertical(11, min: 7, max: 16)
        default: return vertical(7, min: 5, max: 11)
        }
    }

    var stripColumnSpacing: CGFloat {
        scaled(family == .systemLarge ? 5.5 : 3.5, min: 2, max: 8)
    }

    var headerFontSize: CGFloat { scaled(12.5, min: 10, max: 15) }
    var headerIconSize: CGFloat { scaled(11.5, min: 9.5, max: 14) }
    var mediumHeroTitleSize: CGFloat { scaled(14.5, min: 12, max: 18) }
    var largeHeroTitleSize: CGFloat { scaled(19.5, min: 15.5, max: 24) }
    var smallHeroTitleSize: CGFloat { scaled(18.0, min: 14.5, max: 22) }

    var stripIconFrameHeight: CGFloat {
        family == .systemLarge
            ? scaled(21, min: 15, max: 26)
            : scaled(16, min: 12, max: 21)
    }

    var stripActiveIconSize: CGFloat {
        family == .systemLarge
            ? scaled(18.5, min: 14, max: 23)
            : scaled(14.5, min: 11.5, max: 18)
    }

    var stripInactiveIconSize: CGFloat {
        family == .systemLarge
            ? scaled(16, min: 12.5, max: 20)
            : scaled(12.5, min: 10, max: 16)
    }

    var stripNameFontSize: CGFloat { scaled(12.5, min: 10, max: 15) }
    var stripTimeFontSize: CGFloat { scaled(11.5, min: 9.5, max: 14) }
    var heroIconBoxSize: CGFloat { scaled(40, min: 32, max: 50) }
    var heroIconSize: CGFloat { scaled(19, min: 15, max: 24) }
}

// MARK: - Shared Prayer Column Item & Phase Helpers
struct PrayerColumnModel: Identifiable {
    let id: String
    let name: String
    let time: String
    let symbol: String
}

func orderedColumns(for entry: PrayerEntry) -> [PrayerColumnModel] {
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

func heroPhaseCaption(for entry: PrayerEntry) -> String {
    if entry.isCallToPrayer {
        return entry.heroStatusText == "الصلاة" ? "وقت الصلاة" : "الأذان الآن"
    }
    if entry.heroStatusText == "الإقامة" {
        return "انتظار الإقامة"
    }
    return "الصلاة القادمة"
}

func heroCountdownCaption(for entry: PrayerEntry) -> String {
    if entry.isCallToPrayer {
        return "الحالة"
    }
    return entry.heroStatusText == "الإقامة" ? "الإقامة بعد" : "الوقت المتبقي"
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
