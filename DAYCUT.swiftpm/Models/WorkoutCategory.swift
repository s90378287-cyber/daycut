import Foundation

/// 운동 종목 태그 (선택 사항 — 안 골라도 저장할 수 있다).
/// rawValue 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 새 종목은 `other` 앞에 덧붙인다.
enum WorkoutCategory: String, Codable, CaseIterable, Identifiable {
    case tennis
    case running
    case gym
    case pilates
    case swimming
    case yoga
    case hiking
    case cycling
    case soccer
    case badminton
    case tableTennis
    case boxing
    case other

    var id: String { rawValue }

    /// 종목 스티커가 있는 종목 (`other` 제외, 12종)
    static let sports: [WorkoutCategory] = allCases.filter { $0 != .other }

    /// 한글 이름 (화면 표시)
    var title: String {
        switch self {
        case .tennis: return "테니스"
        case .running: return "러닝"
        case .gym: return "헬스"
        case .pilates: return "필라테스"
        case .swimming: return "수영"
        case .yoga: return "요가"
        case .hiking: return "등산"
        case .cycling: return "사이클"
        case .soccer: return "축구"
        case .badminton: return "배드민턴"
        case .tableTennis: return "탁구"
        case .boxing: return "복싱"
        case .other: return "기타"
        }
    }

    /// 영어 미니멀 스탬프 · 종목 스티커 라벨에 쓰는 이름
    var englishTitle: String {
        switch self {
        case .tennis: return "TENNIS"
        case .running: return "RUN"
        case .gym: return "GYM"
        case .pilates: return "PILATES"
        case .swimming: return "SWIM"
        case .yoga: return "YOGA"
        case .hiking: return "HIKE"
        case .cycling: return "CYCLE"
        case .soccer: return "SOCCER"
        case .badminton: return "BADMINTON"
        case .tableTennis: return "PING PONG"
        case .boxing: return "BOXING"
        case .other: return "MOVE"
        }
    }

    /// 미니 아이콘 (SF Symbols, 라인 스타일) — 종목 칩 · 날짜+종목 스탬프
    var symbolName: String {
        switch self {
        case .tennis: return "tennisball"
        case .running: return "figure.run"
        case .gym: return "dumbbell"
        case .pilates: return "figure.pilates"
        case .swimming: return "figure.pool.swim"
        case .yoga: return "figure.yoga"
        case .hiking: return "figure.hiking"
        case .cycling: return "figure.outdoor.cycle"
        case .soccer: return "figure.soccer"
        case .badminton: return "figure.badminton"
        case .tableTennis: return "figure.table.tennis"
        case .boxing: return "figure.boxing"
        case .other: return "figure.mixed.cardio"
        }
    }
}
