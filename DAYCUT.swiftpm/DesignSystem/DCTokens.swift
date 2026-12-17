import SwiftUI

/// DAYCUT 색 토큰. 사용자가 고른 테마(`AppTheme`: 다크/라이트 바탕 + 포인트 1색)를 따른다.
/// 화면 코드에서 색을 직접 쓰지 않고 이 토큰만 쓴다.
///
/// 값은 `ThemeStore.shared.theme` 에서 그때그때 꺼낸다. View 의 body 에서 읽으면 Observation 이
/// 테마 변경을 추적해 바로 다시 그린다.
enum DCColor {
    private static var theme: AppTheme { ThemeStore.shared.theme }

    /// 앱 바탕 (다크: 거의 검정 · 라이트: 오프화이트)
    static var background: Color { Color(dc: theme.background) }
    /// 카드 · 빈 날짜 칸
    static var surface: Color { Color(dc: theme.surface) }
    /// 한 단계 도드라진 면 (꺼진 버튼 바탕 등)
    static var surfaceRaised: Color { Color(dc: theme.surfaceRaised) }
    /// 구분선
    static var line: Color { Color(dc: theme.ink).opacity(theme.mode == .dark ? 0.12 : 0.1) }
    /// 기본 글자
    static var textPrimary: Color { Color(dc: theme.textPrimary) }
    /// 보조 글자
    static var textSecondary: Color { Color(dc: theme.ink).opacity(theme.mode == .dark ? 0.56 : 0.58) }
    /// 흐린 글자 (아직 오지 않은 날 등)
    static var textTertiary: Color { Color(dc: theme.ink).opacity(theme.mode == .dark ? 0.26 : 0.3) }
    /// 포인트 — 주요 버튼 · 배지 · 선택된 칩 바탕
    static var accent: Color { Color(dc: theme.accentFill) }
    /// 포인트 위 글자 (포인트 밝기에 따라 검정/흰색 자동)
    static var onAccent: Color { Color(dc: theme.onAccent) }
    /// 바탕 위 포인트 글자 · 테두리 (오늘 날짜 · 뒤로 버튼). 라이트 바탕에서 너무 밝은 포인트는 조금 진하게 한다
    static var accentForeground: Color { Color(dc: theme.accentForeground) }
    /// 경고 · 오류 안내
    static let warning = Color(red: 1.0, green: 0.42, blue: 0.29)
    /// 스탬프 흰색 · 검정 (사진 위 글자라 테마와 상관없이 고정)
    static let stampWhite = Color.white
    static let stampBlack = Color(red: 0.04, green: 0.04, blue: 0.04)
    /// 지금 바탕 모드에 맞는 시스템 색 구성 (내비게이션 제목 · 알림 · 색 고르기 화면)
    static var colorScheme: ColorScheme { theme.mode == .dark ? .dark : .light }
}

extension Color {
    init(dc rgb: DCRGB) {
        self.init(.sRGB, red: rgb.r, green: rgb.g, blue: rgb.b, opacity: 1)
    }
}

/// 글꼴 토큰. 시스템 서체만 쓴다 (숫자는 고정폭으로 맞춘다).
enum DCFont {
    /// 홈 상단 "2026.12"
    static let monthTitle = Font.system(size: 34, weight: .heavy, design: .default).monospacedDigit()
    /// 화면 제목
    static let screenTitle = Font.system(size: 20, weight: .bold)
    /// 워드마크 "DAYCUT."
    static let wordmark = Font.system(size: 15, weight: .black).width(.condensed)
    /// 배지 "14 CUTS"
    static let badge = Font.system(size: 12, weight: .heavy).monospacedDigit()
    /// 요일 머리글 "S M T …"
    static let weekdayHeader = Font.system(size: 11, weight: .semibold)
    /// 캘린더 날짜 숫자
    static let dayNumber = Font.system(size: 12, weight: .semibold).monospacedDigit()
    static let body = Font.system(size: 15, weight: .regular)
    static let bodyStrong = Font.system(size: 15, weight: .semibold)
    static let caption = Font.system(size: 12, weight: .medium)
    static let button = Font.system(size: 17, weight: .bold)
}

enum DCSpacing {
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    /// 화면 좌우 여백
    static let screen: CGFloat = 16
}

enum DCRadius {
    static let cell: CGFloat = 6
    static let card: CGFloat = 14
    static let button: CGFloat = 16
    static let capsule: CGFloat = 999
}

enum DCLayout {
    /// 9:16 세로 캔버스 (가로 / 세로)
    static let storyAspect: CGFloat = 9.0 / 16.0
    /// 캘린더 칸 (가로 / 세로)
    static let calendarCellAspect: CGFloat = 3.0 / 4.0
    /// 기록 추가 화면 9:16 미리보기 높이
    static let addCanvasHeight: CGFloat = 420
    /// 상세 화면 9:16 미리보기 높이
    static let detailCanvasHeight: CGFloat = 460
    /// 스탬프 편집 · 월간 결산 9:16 미리보기 높이
    static let stampCanvasHeight: CGFloat = 440
    /// 미리보기용 스탬프 오버레이를 그리는 크기 (1080×1920 의 절반, 같은 배치로 줄어든다)
    static let stampPreviewRenderSize = CGSize(width: 540, height: 960)
    /// 주요 버튼 높이
    static let primaryButtonHeight: CGFloat = 56
    /// 스탬프 편집 화면의 그림 스티커 타일 크기
    static let stickerTileSide: CGFloat = 64
}
