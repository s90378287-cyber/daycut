import Foundation

/// 운동 종목 태그 (선택 사항 — 안 골라도 저장할 수 있다).
/// rawValue 는 저장 파일(JSON)에 들어가므로 바꾸지 않는다. 새 종목은 `other` 앞에 덧붙인다 (기존 값은 그대로).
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
    case ballet
    case golf
    case pickleball
    case walking
    case homeWorkout
    case climbing
    case basketball
    case crossfit
    case hyrox
    case other

    var id: String { rawValue }

    /// 한글 이름 (화면 표시)
    var title: String {
        switch self {
        case .tennis: return L10n.s("테니스")
        case .running: return L10n.s("러닝")
        case .gym: return L10n.s("헬스")
        case .pilates: return L10n.s("필라테스")
        case .swimming: return L10n.s("수영")
        case .yoga: return L10n.s("요가")
        case .hiking: return L10n.s("등산")
        case .cycling: return L10n.s("사이클")
        case .soccer: return L10n.s("축구")
        case .badminton: return L10n.s("배드민턴")
        case .tableTennis: return L10n.s("탁구")
        case .boxing: return L10n.s("복싱")
        case .ballet: return L10n.s("발레")
        case .golf: return L10n.s("골프")
        case .pickleball: return L10n.s("피클볼")
        case .walking: return L10n.s("걷기")
        case .homeWorkout: return L10n.s("홈트")
        case .climbing: return L10n.s("클라이밍")
        case .basketball: return L10n.s("농구")
        case .crossfit: return L10n.s("크로스핏")
        case .hyrox: return L10n.s("하이록스")
        case .other: return L10n.s("기타")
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
        case .hiking: return "HIKE"
        case .cycling: return "CYCLE"
        case .soccer: return "SOCCER"
        case .badminton: return "BADMINTON"
        case .tableTennis: return "PING PONG"
        case .boxing: return "BOXING"
        case .ballet: return "BALLET"
        case .golf: return "GOLF"
        case .pickleball: return "PICKLEBALL"
        case .walking: return "WALK"
        case .homeWorkout: return "HOME"
        case .climbing: return "CLIMB"
        case .basketball: return "BASKETBALL"
        case .crossfit: return "CROSSFIT"
        case .hyrox: return "HYROX"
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
        case .hiking: return "figure.hiking"
        case .cycling: return "figure.outdoor.cycle"
        case .soccer: return "figure.soccer"
        case .badminton: return "figure.badminton"
        case .tableTennis: return "figure.table.tennis"
        case .boxing: return "figure.boxing"
        case .ballet: return "figure.barre"
        case .golf: return "figure.golf"
        case .pickleball: return "figure.pickleball"
        case .walking: return "figure.walk"
        case .homeWorkout: return "figure.core.training"
        case .climbing: return "figure.climbing"
        case .basketball: return "figure.basketball"
        case .crossfit: return "figure.cross.training"
        case .hyrox: return "figure.highintensity.intervaltraining"
        case .other: return "figure.mixed.cardio"
        }
    }
}
