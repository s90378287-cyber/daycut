import SwiftUI

/// DAYCUT 색 토큰. 중성적인 블랙 · 오프화이트 + 포인트 1색(라임).
/// 화면 코드에서 색을 직접 쓰지 않고 이 토큰만 쓴다.
enum DCColor {
    /// 앱 바탕 (거의 검정)
    static let background = Color(red: 0.055, green: 0.055, blue: 0.055)
    /// 카드 · 빈 날짜 칸
    static let surface = Color(red: 0.11, green: 0.11, blue: 0.11)
    /// 한 단계 밝은 면 (선택된 칩 바탕 등)
    static let surfaceRaised = Color(red: 0.17, green: 0.17, blue: 0.17)
    /// 구분선
    static let line = Color.white.opacity(0.12)
    /// 기본 글자
    static let textPrimary = Color(red: 0.96, green: 0.96, blue: 0.94)
    /// 보조 글자
    static let textSecondary = Color.white.opacity(0.56)
    /// 흐린 글자 (아직 오지 않은 날 등)
    static let textTertiary = Color.white.opacity(0.26)
    /// 포인트 (라임) — 주요 버튼 · 오늘 표시 · 배지
    static let accent = Color(red: 0.86, green: 1.0, blue: 0.24)
    /// 포인트 위 글자
    static let onAccent = Color(red: 0.055, green: 0.055, blue: 0.055)
    /// 경고 · 오류 안내
    static let warning = Color(red: 1.0, green: 0.42, blue: 0.29)
    /// 스탬프 흰색 · 검정
    static let stampWhite = Color.white
    static let stampBlack = Color(red: 0.04, green: 0.04, blue: 0.04)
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
}
