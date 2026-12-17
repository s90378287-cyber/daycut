import Foundation

/// 운동 종목 태그 (선택 사항 — 안 골라도 저장할 수 있다).
/// rawValue 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다.
enum WorkoutCategory: String, Codable, CaseIterable, Identifiable {
    case tennis
    case running
    case gym
    case pilates
    case swimming
    case yoga
    case other

    var id: String { rawValue }

    /// 한글 이름 (화면 표시)
    var title: String {
        switch self {
        case .tennis: return "테니스"
        case .running: return "러닝"
        case .gym: return "헬스"
        case .pilates: return "필라테스"
        case .swimming: return "수영"
        case .yoga: return "요가"
        case .other: return "기타"
        }
    }

    /// 영어 미니멀 스탬프에 쓰는 이름
    var englishTitle: String {
        switch self {
        case .tennis: return "TENNIS"
        case .running: return "RUN"
        case .gym: return "GYM"
        case .pilates: return "PILATES"
        case .swimming: return "SWIM"
        case .yoga: return "YOGA"
        case .other: return "MOVE"
        }
    }

    /// 미니 아이콘 (SF Symbols, 라인 스타일)
    var symbolName: String {
        switch self {
        case .tennis: return "tennisball"
        case .running: return "figure.run"
        case .gym: return "dumbbell"
        case .pilates: return "figure.pilates"
        case .swimming: return "figure.pool.swim"
        case .yoga: return "figure.yoga"
        case .other: return "figure.mixed.cardio"
        }
    }
}
