import SwiftUI

/// 테마 하나의 색 토큰 묶음. 앱 화면은 지금 테마로 만든 `DCColor`, 위젯은 앱이 넘긴 테마(`WidgetSnapshot.theme`)로 만든다.
/// 위젯 확장도 이 파일을 컴파일한다 → 앱 전용 타입을 쓰지 않는다.
struct DCPalette {
    let theme: AppTheme
    private var palette: AppTheme.Palette { theme.palette }

    /// 앱 바탕
    var background: Color { Color(palette.background) }
    /// 카드 · 빈 날짜 칸
    var surface: Color { Color(palette.surface) }
    /// 한 단계 다른 면 (꺼진 버튼 바탕 등)
    var surfaceRaised: Color { Color(palette.surfaceRaised) }
    /// 캘린더 빈 날짜 칸 (테두리 없는 은은한 면)
    var cellSurface: Color { Color(palette.cellSurface) }
    /// 구분선
    var line: Color { Color(palette.textPrimary).opacity(palette.lineOpacity) }
    /// 기본 글자
    var textPrimary: Color { Color(palette.textPrimary) }
    /// 보조 글자
    var textSecondary: Color { Color(palette.textPrimary).opacity(palette.textSecondaryOpacity) }
    /// 흐린 글자 (아직 오지 않은 날 등)
    var textTertiary: Color { Color(palette.textPrimary).opacity(palette.textTertiaryOpacity) }
    /// 포인트 — 주요 버튼 · 오늘 표시 · 배지 · 선택된 칩 (바탕으로 쓴다)
    var accent: Color { Color(theme.accentRGB) }
    /// 포인트 위 글자 (포인트 밝기에 따라 검정 · 흰색 자동)
    var onAccent: Color { Color(theme.onAccentRGB) }
    /// 바탕 위 글자 · 아이콘으로 쓰는 포인트 (라이트 바탕에서 밝은 포인트는 어둡게 보정)
    var accentInk: Color { Color(theme.accentInkRGB) }
    /// SwiftUI 색 모드 (다크 · 라이트)
    var colorScheme: ColorScheme { theme.mode == .dark ? .dark : .light }
}

/// DAYCUT 색 토큰. 바탕 · 글자는 배경 모드(다크 · 라이트), 포인트 색은 사용자가 고른 테마(`ThemeStore`)를 따른다.
/// 화면 코드에서 색을 직접 쓰지 않고 이 토큰만 쓴다.
/// 화면 body 에서 읽으면 테마가 바뀔 때 (Observation) 바로 다시 그려진다.
enum DCColor {
    private static var current: DCPalette { DCPalette(theme: ThemeStore.shared.theme) }

    /// 앱 바탕
    static var background: Color { current.background }
    /// 카드 · 빈 날짜 칸
    static var surface: Color { current.surface }
    /// 한 단계 다른 면 (꺼진 버튼 바탕 등)
    static var surfaceRaised: Color { current.surfaceRaised }
    /// 캘린더 빈 날짜 칸 (테두리 없는 은은한 면)
    static var cellSurface: Color { current.cellSurface }
    /// 사진 위 글자 · 아이콘을 읽히게 까는 어두운 그라데이션(스크림) 시작 색
    static let scrim = Color.black.opacity(0.55)
    /// 구분선
    static var line: Color { current.line }
    /// 기본 글자
    static var textPrimary: Color { current.textPrimary }
    /// 보조 글자
    static var textSecondary: Color { current.textSecondary }
    /// 흐린 글자 (아직 오지 않은 날 등)
    static var textTertiary: Color { current.textTertiary }
    /// 포인트 — 주요 버튼 · 오늘 표시 · 배지 · 선택된 칩 (바탕으로 쓴다)
    static var accent: Color { current.accent }
    /// 포인트 위 글자 (포인트 밝기에 따라 검정 · 흰색 자동)
    static var onAccent: Color { current.onAccent }
    /// 바탕 위 글자 · 아이콘으로 쓰는 포인트 (라이트 바탕에서 밝은 포인트는 어둡게 보정)
    static var accentInk: Color { current.accentInk }
    /// 경고 · 오류 안내
    static let warning = Color(red: 1.0, green: 0.42, blue: 0.29)
    /// 스탬프 흰색 · 검정
    static let stampWhite = Color.white
    static let stampBlack = Color(red: 0.04, green: 0.04, blue: 0.04)
    /// SwiftUI 색 모드 (다크 · 라이트)
    static var colorScheme: ColorScheme { current.colorScheme }
}

extension Color {
    init(_ rgb: ThemeRGB) {
        self.init(.sRGB, red: rgb.red, green: rgb.green, blue: rgb.blue, opacity: 1)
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
    /// 작은 영문 라벨 · 인라인 배지 ("1 CUT" · "3일", 1.4)
    static let label = Font.system(size: 12, weight: .semibold).monospacedDigit()
    /// 미니멀 탭 글자 (스탬프 편집기 언더라인 탭, 1.4)
    static let tab = Font.system(size: 14, weight: .semibold)
    static let tabSelected = Font.system(size: 14, weight: .bold)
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
    /// 상세 화면 9:16 미리보기 높이 (1.4: 미디어가 주인공 — 세로 비율이 온전히 크게)
    static let detailCanvasHeight: CGFloat = 540
    /// 컷 상세 종목 바꾸기 시트 높이 (1.5)
    static let categorySheetHeight: CGFloat = 240
    /// 컷 상세 메모 · Apple 건강 한 줄 행 높이 (1.4)
    static let compactRowHeight: CGFloat = 48
    /// 색 동그라미 (스탬프 편집기, 1.4)
    static let swatchSize: CGFloat = 28
    /// 언더라인 탭 밑줄 두께
    static let tabUnderline: CGFloat = 2
    /// 오늘 칸 테두리 두께
    static let todayStroke: CGFloat = 1.5
    /// 스탬프 편집 · 월간 결산 9:16 미리보기 높이
    static let stampCanvasHeight: CGFloat = 440
    /// 스탬프 편집 캔버스의 가장 작은 높이 (작은 화면) · 화면 높이 중 캔버스 몫
    static let stampEditorMinCanvasHeight: CGFloat = 300
    static let stampEditorCanvasShare: CGFloat = 0.62
    /// 스탬프 편집 캔버스의 가장 큰 높이 (1.4: 아래 버튼을 한 줄로 줄인 만큼 미리보기를 키운다)
    static let stampEditorMaxCanvasHeight: CGFloat = 470
    /// 미리보기용 스탬프 오버레이를 그리는 크기 (1080×1920 의 절반, 같은 배치로 줄어든다)
    static let stampPreviewRenderSize = CGSize(width: 540, height: 960)
    /// 주요 버튼 높이
    static let primaryButtonHeight: CGFloat = 56
}
