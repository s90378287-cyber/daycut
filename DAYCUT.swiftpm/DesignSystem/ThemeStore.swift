import Foundation
import Observation

/// 지금 고른 앱 테마를 들고 UserDefaults 에 저장한다.
///
/// `DCColor` 가 `ThemeStore.shared.theme` 을 읽으므로, 테마를 바꾸면 그 색을 쓰는 화면이
/// Observation 으로 바로 다시 그려진다 (캘린더 오늘 테두리 · N CUTS 배지 · 주요 버튼 · 선택된 칩).
@Observable
final class ThemeStore {
    static let shared = ThemeStore(defaults: .standard)

    enum Key {
        static let mode = "dc.theme.mode"
        static let accent = "dc.theme.accent"
        static let customAccent = "dc.theme.customAccent"
    }

    /// 사용자 지정 색을 고를 때 쓰는 값 (기본 색을 골라도 마지막 사용자 색은 기억한다)
    private(set) var lastCustomAccent: DCRGB

    /// 바꿀 때는 아래 set… 함수를 쓴다 (바로 저장된다)
    private(set) var theme: AppTheme

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        let custom = defaults.string(forKey: Key.customAccent).flatMap { DCRGB(hex: $0) } ?? DCRGB(0.98, 0.36, 0.78)
        lastCustomAccent = custom
        let mode = defaults.string(forKey: Key.mode).flatMap(ThemeMode.init(rawValue:)) ?? AppTheme.default.mode
        let accent: AccentChoice
        switch defaults.string(forKey: Key.accent) {
        case "custom"?:
            accent = .custom(custom)
        case let raw?:
            accent = AccentPreset(rawValue: raw).map(AccentChoice.preset) ?? AppTheme.default.accent
        case nil:
            accent = AppTheme.default.accent
        }
        theme = AppTheme(mode: mode, accent: accent)
    }

    func setMode(_ mode: ThemeMode) {
        theme.mode = mode
        save()
    }

    func setAccent(_ preset: AccentPreset) {
        theme.accent = .preset(preset)
        save()
    }

    func setCustomAccent(_ rgb: DCRGB) {
        lastCustomAccent = rgb
        theme.accent = .custom(rgb)
        save()
    }

    func reset() {
        theme = .default
        save()
    }

    private func save() {
        defaults.set(theme.mode.rawValue, forKey: Key.mode)
        switch theme.accent {
        case .preset(let preset):
            defaults.set(preset.rawValue, forKey: Key.accent)
        case .custom(let rgb):
            defaults.set("custom", forKey: Key.accent)
            defaults.set(rgb.hex, forKey: Key.customAccent)
        }
    }
}
