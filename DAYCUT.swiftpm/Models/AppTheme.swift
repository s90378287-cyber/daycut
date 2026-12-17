import Foundation

/// sRGB 색 (0...1). 테마 계산(밝기 · 대비)을 SwiftUI 없이 할 수 있게 숫자로 들고 다닌다.
struct DCRGB: Hashable, Codable {
    var r: Double
    var g: Double
    var b: Double

    init(_ r: Double, _ g: Double, _ b: Double) {
        self.r = min(max(r, 0), 1)
        self.g = min(max(g, 0), 1)
        self.b = min(max(b, 0), 1)
    }

    /// "#RRGGBB" (대소문자 · # 없음 모두 받는다)
    init?(hex: String) {
        var text = hex.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("#") { text.removeFirst() }
        guard text.count == 6, let value = UInt32(text, radix: 16) else { return nil }
        self.init(
            Double((value >> 16) & 0xFF) / 255,
            Double((value >> 8) & 0xFF) / 255,
            Double(value & 0xFF) / 255
        )
    }

    var hex: String {
        String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }

    /// WCAG 상대 밝기 (0 = 검정, 1 = 흰색)
    var relativeLuminance: Double {
        func linear(_ c: Double) -> Double {
            c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    /// WCAG 대비 (1 ~ 21)
    func contrast(with other: DCRGB) -> Double {
        let a = relativeLuminance, b = other.relativeLuminance
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    /// 다른 색 쪽으로 amount(0...1) 만큼 섞는다
    func mixed(with other: DCRGB, amount: Double) -> DCRGB {
        let t = min(max(amount, 0), 1)
        return DCRGB(r + (other.r - r) * t, g + (other.g - g) * t, b + (other.b - b) * t)
    }

    static let black = DCRGB(0, 0, 0)
    static let white = DCRGB(1, 1, 1)
}

/// 앱 바탕 모드
enum ThemeMode: String, CaseIterable, Identifiable {
    case dark
    case light

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: return "다크"
        case .light: return "라이트"
        }
    }
}

/// 기본 포인트 색 5종. rawValue 는 설정(UserDefaults)에 저장되므로 바꾸지 않는다.
enum AccentPreset: String, CaseIterable, Identifiable {
    case neonLime
    case coralPink
    case skyBlue
    case lavender
    case warmOrange

    var id: String { rawValue }

    var title: String {
        switch self {
        case .neonLime: return "네온 라임"
        case .coralPink: return "코랄 핑크"
        case .skyBlue: return "스카이 블루"
        case .lavender: return "라벤더"
        case .warmOrange: return "웜 오렌지"
        }
    }

    var rgb: DCRGB {
        switch self {
        case .neonLime: return DCRGB(0.86, 1.0, 0.24)
        case .coralPink: return DCRGB(1.0, 0.45, 0.52)
        case .skyBlue: return DCRGB(0.35, 0.72, 1.0)
        case .lavender: return DCRGB(0.71, 0.62, 1.0)
        case .warmOrange: return DCRGB(1.0, 0.58, 0.2)
        }
    }
}

/// 포인트 색 선택: 기본 5종 중 하나 또는 사용자가 고른 색
enum AccentChoice: Hashable {
    case preset(AccentPreset)
    case custom(DCRGB)

    var rgb: DCRGB {
        switch self {
        case .preset(let preset): return preset.rgb
        case .custom(let rgb): return rgb
        }
    }
}

/// 사용자가 고른 앱 색 테마 (바탕 모드 + 포인트 색).
/// `DCColor` 가 지금 테마(`ThemeStore.shared.theme`)에서 색을 꺼내 쓴다.
struct AppTheme: Hashable {
    var mode: ThemeMode
    var accent: AccentChoice

    static let `default` = AppTheme(mode: .dark, accent: .preset(.neonLime))

    // MARK: - 바탕 · 글자

    /// 앱 바탕
    var background: DCRGB {
        mode == .dark ? DCRGB(0.055, 0.055, 0.055) : DCRGB(0.965, 0.965, 0.955)
    }

    /// 카드 · 빈 날짜 칸
    var surface: DCRGB {
        mode == .dark ? DCRGB(0.11, 0.11, 0.11) : DCRGB(1, 1, 1)
    }

    /// 한 단계 도드라진 면
    var surfaceRaised: DCRGB {
        mode == .dark ? DCRGB(0.17, 0.17, 0.17) : DCRGB(0.9, 0.9, 0.89)
    }

    /// 기본 글자
    var textPrimary: DCRGB {
        mode == .dark ? DCRGB(0.96, 0.96, 0.94) : DCRGB(0.07, 0.07, 0.07)
    }

    /// 보조 글자 · 구분선의 바탕색 (투명도와 함께 쓴다)
    var ink: DCRGB {
        mode == .dark ? .white : .black
    }

    // MARK: - 포인트

    /// 포인트 색 (버튼 · 배지 · 선택된 칩 바탕)
    var accentFill: DCRGB { accent.rgb }

    /// 포인트 색 위 글자: 검정 · 흰색 중 대비가 큰 쪽 (밝은 포인트 → 검정, 어두운 포인트 → 흰색)
    var onAccent: DCRGB {
        let dark = DCRGB(0.055, 0.055, 0.055)
        return accentFill.contrast(with: dark) >= accentFill.contrast(with: .white) ? dark : .white
    }

    /// 바탕 위에 포인트 색으로 쓰는 글자 · 테두리 (오늘 날짜 숫자 · 테두리, 뒤로 버튼).
    /// 바탕과 대비가 3:1 보다 낮으면(라이트 바탕 위 라임 등) 글자색 쪽으로 조금씩 섞어 읽히게 한다.
    var accentForeground: DCRGB {
        let base = accentFill
        let minimum = 3.0
        guard base.contrast(with: background) < minimum else { return base }
        var amount = 0.1
        while amount < 0.95 {
            let candidate = base.mixed(with: textPrimary, amount: amount)
            if candidate.contrast(with: background) >= minimum { return candidate }
            amount += 0.1
        }
        return base.mixed(with: textPrimary, amount: 0.95)
    }
}
