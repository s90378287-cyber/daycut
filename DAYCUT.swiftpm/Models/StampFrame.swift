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

/// 운동 데이터 (프레임 스탬프의 메타 줄 · 데이터 행, 컷 상세 한 줄).
///
/// 1.2: 컷 상세의 "Apple 건강에서 운동 불러오기"로 고른 운동 값을 `WorkoutCut.metrics` 에 저장한다
/// (`Services/HealthWorkoutImporter.swift`, 읽기만). 빈 값은 화면 · 스탬프에서 자동으로 빠진다.
/// 1.3: 운동 기록 스탬프(`metrics.*`)가 종목 이름을 찍도록 건강 운동 종류(`activityType` · `activityName`)를 함께 저장한다.
/// 두 칸은 선택이라 1.2 파일(두 칸 없음)도 그대로 읽히고, 1.2 앱은 모르는 칸을 무시한다.
/// 속성 이름 · 타입은 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 값이 없는 칸은 파일에 쓰지 않는다
/// (자동 Codable 은 nil 인 선택 칸을 `encodeIfPresent` / `decodeIfPresent` 로 다룬다).
struct WorkoutMetrics: Hashable, Codable {
    /// 운동 시간 (초)
    var duration: TimeInterval?
    /// 활동 칼로리 (kcal)
    var activeCalories: Int?
    /// 평균 심박 (BPM)
    var averageHeartRate: Int?
    /// 건강 운동 종류 코드 (`HKWorkoutActivityType.rawValue`, 1.3)
    var activityType: Int?
    /// 스탬프에 바로 찍는 짧은 종목 이름 (예: `TENNIS` · `DANCE` · 기록 앱 이름, 1.3)
    var activityName: String?

    static let empty = WorkoutMetrics()

    /// 숫자(시간 · 칼로리 · 심박)가 하나라도 있는지
    var hasNumbers: Bool { duration != nil || activeCalories != nil || averageHeartRate != nil }

    /// 숫자도 종목도 없음
    var isEmpty: Bool { !hasNumbers && activityType == nil && activityName == nil }

    /// 저장 · 표시 전에 정리: 0 이하 값은 "없음"(nil)으로, 빈 종목 이름도 nil, 전부 없으면 nil
    var cleaned: WorkoutMetrics? {
        var result = self
        if let value = duration, !(value > 0) { result.duration = nil }
        if let value = activeCalories, value <= 0 { result.activeCalories = nil }
        if let value = averageHeartRate, value <= 0 { result.averageHeartRate = nil }
        if let name = activityName?.trimmingCharacters(in: .whitespacesAndNewlines) {
            result.activityName = name.isEmpty ? nil : name
        }
        return result.isEmpty ? nil : result
    }

    /// 컷 상세 한 줄: "1시간 30분 · 612 kcal · 평균 148 BPM" (있는 값만)
    var summaryLine: String? {
        var parts: [String] = []
        if let duration {
            let formatter = DateComponentsFormatter()
            formatter.allowedUnits = duration >= 3600 ? [.hour, .minute] : [.minute, .second]
            formatter.unitsStyle = .abbreviated
            formatter.zeroFormattingBehavior = .dropAll
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = L10n.locale
            formatter.calendar = calendar
            if let text = formatter.string(from: duration.rounded()) { parts.append(text) }
        }
        if let activeCalories { parts.append(L10n.f("%lld kcal", activeCalories)) }
        if let averageHeartRate { parts.append(L10n.f("평균 %lld BPM", averageHeartRate)) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

extension WorkoutCut {
    /// 스탬프에 넘길 운동 데이터 (없으면 빈 값 → 데이터 칸이 빠진다)
    var stampMetrics: WorkoutMetrics { metrics ?? .empty }

    /// 메모 스탬프(`memo.*`)에 넘길 한 줄 메모 (정리한 값, 없으면 nil)
    var stampMemo: String? { WorkoutCut.cleanedMemo(memo) }

    /// 기록한 시각 (프레임 스탬프의 `08:30 AM` · `16:45`). 그날 남긴 컷만 — 지난 날짜를 나중에 남겼으면 nil.
    var recordedTime: Date? {
        CutDay(date: createdAt) == day ? createdAt : nil
    }
}
