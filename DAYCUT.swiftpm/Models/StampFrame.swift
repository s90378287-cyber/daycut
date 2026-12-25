import Foundation

/// 프레임 스탬프: 9:16 화면 전체에 얹는 감성 템플릿 (에디토리얼 · 스포츠 데이터 · 레트로 필름).
///
/// - 한 컷에 하나만 붙는다. 끌기 · 크기 · 회전 없이 늘 화면 전체에 맞춰 그리고, 다른 스탬프 · 스티커보다 아래에 깔린다.
/// - 저장은 일반 스탬프와 같은 `StampSelection` (presetID = `frame.<rawValue>`, 색 = 글자 · 선 색).
///   presetID 는 저장 파일에 들어가므로 바꾸지 않는다. 이 종류를 모르는 예전 앱은 그냥 그리지 않는다.
/// - 그림은 `StampRenderer+Frame.swift` 한 곳에서 그린다 (편집 캔버스 · 9:16 사진/영상 카드 · 월간 영상 모두 같은 그림).
/// - 프레임마다 DAYCUT 표기가 들어 있어, 프레임을 붙인 컷에는 기본 워터마크를 따로 얹지 않는다.
/// - 그림 속 글자(`DEC 25, 2026`, `DAY 11`, `TIME` …)는 디자인이라 화면 언어와 상관없이 영어로 그린다.
///   편집기 이름 · 설명 · 접근성 이름만 한국어 · 영어로 바뀐다.
enum StampFrame: String, CaseIterable, Identifiable {
    /// 매거진 타이포: 세리프 날짜 + 굵은 DAY N + 헤어라인, 아래 자간 넓은 메타 줄
    case editorial
    /// 스포츠 데이터: 라임 세로 바 + 굵은 기울임 숫자 · 종목, 아래 그라데이션 위 데이터 행
    case sportsData
    /// 레트로 필름: 뷰파인더 모서리 · REC · 배터리 · 앰버 디지털 날짜
    case retroFilm

    var id: String { rawValue }

    static let presetPrefix = "frame."

    var presetID: String { Self.presetPrefix + rawValue }

    init?(presetID: String) {
        guard presetID.hasPrefix(Self.presetPrefix) else { return nil }
        self.init(rawValue: String(presetID.dropFirst(Self.presetPrefix.count)))
    }

    /// 편집기 이름 (화면 언어)
    var title: String {
        switch self {
        case .editorial: return L10n.s("에디토리얼")
        case .sportsData: return L10n.s("스포츠 데이터")
        case .retroFilm: return L10n.s("레트로 필름")
        }
    }

    /// 편집기 타일 아래 짧은 설명 (화면 언어)
    var detail: String {
        switch self {
        case .editorial: return L10n.s("매거진 타이포")
        case .sportsData: return L10n.s("운동 데이터")
        case .retroFilm: return L10n.s("캠코더 · 필름")
        }
    }

    /// Pro(인앱 결제) 전용 프레임인지. 지금은 표시만 하고 잠그지 않는다 (`FeatureFlags.proStampLock`).
    var isPro: Bool { true }
}

/// 운동 데이터 (프레임 스탬프의 메타 줄 · 데이터 행). 저장 파일에는 들어가지 않는다.
///
/// 지금 앱에는 이 값을 넣는 칸이 없어 늘 비어 있고, 빈 값은 화면에서 자동으로 빠진다.
/// 추후 HealthKit(운동 시간 · 활동 칼로리 · 평균 심박)을 연결하면 `StampContext.metrics` 에 채운다.
struct WorkoutMetrics: Hashable {
    /// 운동 시간 (초)
    var duration: TimeInterval?
    /// 활동 칼로리 (kcal)
    var activeCalories: Int?
    /// 평균 심박 (BPM)
    var averageHeartRate: Int?

    static let empty = WorkoutMetrics()

    var isEmpty: Bool { duration == nil && activeCalories == nil && averageHeartRate == nil }
}

extension WorkoutCut {
    /// 기록한 시각 (프레임 스탬프의 `08:30 AM` · `16:45`). 그날 남긴 컷만 — 지난 날짜를 나중에 남겼으면 nil.
    var recordedTime: Date? {
        CutDay(date: createdAt) == day ? createdAt : nil
    }
}
