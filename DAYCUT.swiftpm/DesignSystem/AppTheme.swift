import Foundation
import Observation
import UIKit

/// 0 ~ 1 sRGB 색 (UserDefaults 에 "#RRGGBB" 로 저장한다).
struct ThemeRGB: Equatable, Hashable {
    var red: Double
    var green: Double
    var blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = min(max(red, 0), 1)
        self.green = min(max(green, 0), 1)
        self.blue = min(max(blue, 0), 1)
    }

    init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// UIColor (ColorPicker 가 넘긴 색) 을 sRGB 로 바꾼다. 투명도는 버린다.
    init(_ color: UIColor) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        let srgb = color.cgColor.converted(
            to: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            intent: .defaultIntent, options: nil
        ).map(UIColor.init(cgColor:)) ?? color
        if !srgb.getRed(&r, green: &g, blue: &b, alpha: &a) {
            var white: CGFloat = 0
            srgb.getWhite(&white, alpha: &a)
            r = white; g = white; b = white
        }
        self.init(red: Double(r), green: Double(g), blue: Double(b))
    }

    var hex: String {
        func byte(_ value: Double) -> Int { Int((value * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }

    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }

    /// WCAG 상대 휘도 (0 = 검정, 1 = 흰색)
    var luminance: Double {
        func linear(_ c: Double) -> Double { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// 두 색의 대비 (1 ~ 21)
    func contrast(with other: ThemeRGB) -> Double {
        let a = luminance + 0.05
        let b = other.luminance + 0.05
        return max(a, b) / min(a, b)
    }

    /// 다른 색 쪽으로 섞는다 (amount 0 = 그대로, 1 = other)
    func mixed(with other: ThemeRGB, amount: Double) -> ThemeRGB {
        ThemeRGB(
            red: red + (other.red - red) * amount,
            green: green + (other.green - green) * amount,
            blue: blue + (other.blue - blue) * amount
        )
    }

    static let black = ThemeRGB(red: 0, green: 0, blue: 0)
    static let white = ThemeRGB(red: 1, green: 1, blue: 1)
}

/// 앱 색 테마: 배경(다크 · 라이트) + 포인트 색(프리셋 5종 또는 직접 고른 색).
struct AppTheme: Equatable {
    enum Mode: String, CaseIterable, Identifiable {
        case dark
        case light

        var id: String { rawValue }

        var title: String {
            switch self {
            case .dark: return L10n.s("다크")
            case .light: return L10n.s("라이트")
            }
        }
    }

    enum Accent: String, CaseIterable, Identifiable {
        case lime
        case coral
        case sky
        case lavender
        case orange
        /// 사용자가 ColorPicker 로 고른 색
        case custom

        var id: String { rawValue }

        static let presets: [Accent] = [.lime, .coral, .sky, .lavender, .orange]

        var title: String {
            switch self {
            case .lime: return L10n.s("네온 라임")
            case .coral: return L10n.s("코랄 핑크")
            case .sky: return L10n.s("스카이 블루")
            case .lavender: return L10n.s("라벤더")
            case .orange: return L10n.s("웜 오렌지")
            case .custom: return L10n.s("직접 고른 색")
            }
        }

        /// 프리셋 색 (custom 은 nil — 저장된 색을 쓴다)
        var presetRGB: ThemeRGB? {
            switch self {
            case .lime: return ThemeRGB(red: 0.86, green: 1.0, blue: 0.24)
            case .coral: return ThemeRGB(red: 1.0, green: 0.45, blue: 0.55)
            case .sky: return ThemeRGB(red: 0.35, green: 0.72, blue: 1.0)
            case .lavender: return ThemeRGB(red: 0.71, green: 0.61, blue: 1.0)
            case .orange: return ThemeRGB(red: 1.0, green: 0.60, blue: 0.20)
            case .custom: return nil
            }
        }
    }

    var mode: Mode = .dark
    var accent: Accent = .lime
    /// accent == .custom 일 때 쓰는 색
    var customRGB = ThemeRGB(red: 0.86, green: 1.0, blue: 0.24)

    static let `default` = AppTheme()

    /// 실제 포인트 색
    var accentRGB: ThemeRGB { accent.presetRGB ?? customRGB }

    /// 포인트 색 위 글자: 검정 · 흰색 중 대비가 큰 쪽 (밝은 라임 → 검정, 진한 파랑 → 흰색)
    var onAccentRGB: ThemeRGB {
        let ink = ThemeRGB(red: 0.055, green: 0.055, blue: 0.055)
        return accentRGB.contrast(with: ink) >= accentRGB.contrast(with: .white) ? ink : .white
    }

    /// 바탕 위에 글자 · 아이콘으로 쓸 포인트 색.
    /// 라이트 바탕에서 라임처럼 너무 밝은 색은 읽히도록 어둡게 섞는다 (대비 3:1 이상이 될 때까지).
    var accentInkRGB: ThemeRGB {
        let background = palette.background
        var color = accentRGB
        var step = 0
        let target: ThemeRGB = mode == .dark ? .white : .black
        while color.contrast(with: background) < 3, step < 20 {
            color = color.mixed(with: target, amount: 0.12)
            step += 1
        }
        return color
    }

    var palette: Palette { mode == .dark ? .dark : .light }

    /// 배경 모드별 바탕 · 글자 색
    struct Palette: Equatable {
        let background: ThemeRGB
        let surface: ThemeRGB
        let surfaceRaised: ThemeRGB
        /// 캘린더 빈 날짜 칸 (테두리 없이 아주 은은한 면, 1.4)
        let cellSurface: ThemeRGB
        let textPrimary: ThemeRGB
        /// 보조 글자 · 선은 기본 글자색에 투명도를 준다
        let textSecondaryOpacity: Double
        let textTertiaryOpacity: Double
        let lineOpacity: Double

        static let dark = Palette(
            background: ThemeRGB(red: 0.055, green: 0.055, blue: 0.055),
            surface: ThemeRGB(red: 0.11, green: 0.11, blue: 0.11),
            surfaceRaised: ThemeRGB(red: 0.17, green: 0.17, blue: 0.17),
            cellSurface: ThemeRGB(red: 0.086, green: 0.086, blue: 0.094),
            textPrimary: ThemeRGB(red: 0.96, green: 0.96, blue: 0.94),
            textSecondaryOpacity: 0.58,
            textTertiaryOpacity: 0.28,
            lineOpacity: 0.12
        )

        static let light = Palette(
            background: ThemeRGB(red: 0.965, green: 0.957, blue: 0.94),
            surface: ThemeRGB(red: 1.0, green: 1.0, blue: 1.0),
            surfaceRaised: ThemeRGB(red: 0.89, green: 0.885, blue: 0.87),
            cellSurface: ThemeRGB(red: 0.949, green: 0.949, blue: 0.957),
            textPrimary: ThemeRGB(red: 0.07, green: 0.07, blue: 0.07),
            textSecondaryOpacity: 0.6,
            textTertiaryOpacity: 0.32,
            lineOpacity: 0.12
        )
    }
}

/// 지금 테마. 화면은 `DCColor` 를 통해 읽고, 바뀌면 (Observation) 바로 다시 그려진다.
/// UserDefaults 에 저장해 앱을 다시 켜도 유지된다.
@Observable
final class ThemeStore: @unchecked Sendable {
    static let shared = ThemeStore(defaults: .standard)

    private enum Key {
        static let mode = "theme.mode"
        static let accent = "theme.accent"
        static let customHex = "theme.customHex"
    }

    private(set) var theme: AppTheme

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        var theme = AppTheme.default
        if let raw = defaults.string(forKey: Key.mode), let mode = AppTheme.Mode(rawValue: raw) {
            theme.mode = mode
        }
        if let raw = defaults.string(forKey: Key.accent), let accent = AppTheme.Accent(rawValue: raw) {
            theme.accent = accent
        }
        if let hex = defaults.string(forKey: Key.customHex), let rgb = ThemeRGB(hex: hex) {
            theme.customRGB = rgb
        }
        self.theme = theme
    }

    func setMode(_ mode: AppTheme.Mode) {
        theme.mode = mode
        save()
    }

    func setAccent(_ accent: AppTheme.Accent) {
        theme.accent = accent
        save()
    }

    /// ColorPicker 로 고른 색 → 직접 고른 색으로 저장하고 바로 쓴다
    func setCustomColor(_ rgb: ThemeRGB) {
        theme.customRGB = rgb
        theme.accent = .custom
        save()
    }

    func reset() {
        theme = .default
        defaults.removeObject(forKey: Key.mode)
        defaults.removeObject(forKey: Key.accent)
        defaults.removeObject(forKey: Key.customHex)
    }

    private func save() {
        defaults.set(theme.mode.rawValue, forKey: Key.mode)
        defaults.set(theme.accent.rawValue, forKey: Key.accent)
        defaults.set(theme.customRGB.hex, forKey: Key.customHex)
    }
}
