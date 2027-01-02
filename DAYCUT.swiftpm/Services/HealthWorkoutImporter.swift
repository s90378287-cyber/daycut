import Foundation
import HealthKit

/// Apple 건강(HealthKit)에서 그날 운동을 읽어 `WorkoutMetrics` 로 바꾼다 (1.2, 읽기만 · 기기 안에서만).
/// 1.3: 운동 종류 코드 · 스탬프용 종목 이름(`activityName(for:sourceName:)`)도 함께 담는다.
///
/// - 컷 상세의 "Apple 건강에서 운동 불러오기"를 누르기 전에는 HealthKit 에 아무것도 묻지 않는다
///   (`HKHealthStore` 도 그때 처음 만든다).
/// - 읽기 권한만: 운동(HKWorkoutType) · 활동 칼로리 · 심박. 쓰기 권한은 요청하지 않는다.
/// - HealthKit 은 읽기 거부 여부를 알려 주지 않는다 → 거부했으면 운동 목록이 비어 보이고, 화면이 건강 앱 권한을 안내한다.
/// - entitlement · `NSHealthShareUsageDescription` 이 없는 빌드(Swift Playgrounds · SwiftPM)에서는 `isAvailable` 이 false 라
///   권한을 요청하지 않는다 (요청하면 앱이 멈춘다).
enum HealthWorkoutImporter {
    /// 고를 수 있는 그날 운동 하나
    struct Candidate: Identifiable, Hashable {
        let id: UUID
        let start: Date
        let end: Date
        /// 건강 운동 종류로 맞춘 DAYCUT 종목 (맞는 것이 없으면 nil)
        let category: WorkoutCategory?
        let metrics: WorkoutMetrics
        /// 기록한 앱 · 기기 이름 (예: "운동" · "Nike Run Club")
        let sourceName: String?
    }

    enum ImportError: LocalizedError {
        case unavailable
        case accessFailed

        var errorDescription: String? {
            switch self {
            case .unavailable: return L10n.s("이 기기에서는 Apple 건강을 쓸 수 없어요.")
            case .accessFailed: return L10n.s("Apple 건강에 접근하지 못했어요. 건강 앱에서 DAYCUT 읽기 권한을 확인해 주세요.")
            }
        }
    }

    /// 이 빌드 · 기기에서 Apple 건강을 쓸 수 있는지 (권한을 묻지 않는다)
    static var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
            && Bundle.main.object(forInfoDictionaryKey: "NSHealthShareUsageDescription") != nil
    }

    /// 버튼을 누른 뒤에만 만든다
    private static let store = HKHealthStore()

    /// 읽기만 요청하는 종류
    static var readTypes: Set<HKObjectType> {
        [HKObjectType.workoutType(), HKQuantityType(.activeEnergyBurned), HKQuantityType(.heartRate)]
    }

    /// 읽기 권한을 요청한다 (처음 한 번만 시스템 화면이 뜬다). 사용자가 버튼을 눌렀을 때만 부른다.
    static func requestReadAccess() async throws {
        guard isAvailable else { throw ImportError.unavailable }
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
        } catch {
            print("[health] authorization failed: \(error)")
            throw ImportError.accessFailed
        }
    }

    /// 그날(기기 시간대 0시 ~ 다음 날 0시)에 시작한 운동 · 가까운 순
    static func workouts(on day: CutDay, near reference: Date?) async throws -> [Candidate] {
        guard isAvailable else { throw ImportError.unavailable }
        let calendar = Calendar.daycut
        let start = calendar.startOfDay(for: day.date(calendar: calendar))
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.workout(predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)],
            limit: 30
        )
        let workouts: [HKWorkout]
        do {
            workouts = try await descriptor.result(for: store)
        } catch {
            print("[health] workout query failed: \(error)")
            throw ImportError.accessFailed
        }
        var candidates: [Candidate] = []
        for workout in workouts {
            let heartRate = await averageHeartRate(from: workout.startDate, to: workout.endDate)
            let sourceName = workout.sourceRevision.source.name
            let metrics = WorkoutMetrics(
                duration: workout.duration > 0 ? workout.duration : nil,
                activeCalories: activeCalories(of: workout),
                averageHeartRate: heartRate,
                activityType: Int(workout.workoutActivityType.rawValue),
                activityName: activityName(for: workout.workoutActivityType, sourceName: sourceName)
            )
            candidates.append(Candidate(
                id: workout.uuid,
                start: workout.startDate,
                end: workout.endDate,
                category: WorkoutCategory(healthActivity: workout.workoutActivityType),
                metrics: metrics,
                sourceName: sourceName
            ))
        }
        return sortedByProximity(candidates, to: reference ?? end)
    }

    /// 운동 기록 스탬프에 찍을 종목 이름 (1.3, 화면 언어와 상관없이 영문 대문자)
    /// 1. DAYCUT 종목으로 맞는 종류 → 그 종목 배지 영문(`WorkoutCategory.englishTitle`, 예: 테니스 → `TENNIS`)
    /// 2. DAYCUT 에 없는 워치 운동 → 짧은 영문 이름표(`otherActivityNames`, 예: 댄스 → `DANCE`)
    /// 3. 그래도 없으면 기록 앱 · 기기 이름(예: `NIKE RUN CLUB`), 그것도 없으면 `WORKOUT`
    static func activityName(for type: HKWorkoutActivityType, sourceName: String?) -> String {
        if let category = WorkoutCategory(healthActivity: type) { return category.englishTitle }
        if let name = otherActivityNames[type] { return name }
        if let source = sourceName?.trimmingCharacters(in: .whitespacesAndNewlines), !source.isEmpty {
            return source.uppercased(with: Locale(identifier: "en_US_POSIX"))
        }
        return "WORKOUT"
    }

    /// DAYCUT 종목에 없는 건강 운동 종류 → 스탬프 이름 (영문 대문자, 짧게)
    static let otherActivityNames: [HKWorkoutActivityType: String] = [
        .socialDance: "DANCE", .cardioDance: "DANCE",
        .downhillSkiing: "SKI", .crossCountrySkiing: "XC SKI", .snowboarding: "SNOWBOARD", .snowSports: "SNOW",
        .skatingSports: "SKATE", .curling: "CURLING",
        .rowing: "ROWING", .paddleSports: "PADDLE", .sailing: "SAILING", .surfingSports: "SURF",
        .waterFitness: "WATER FITNESS", .waterPolo: "WATER POLO", .waterSports: "WATER SPORTS", .underwaterDiving: "DIVING",
        .jumpRope: "JUMP ROPE", .highIntensityIntervalTraining: "HIIT", .coreTraining: "CORE",
        .flexibility: "STRETCH", .cooldown: "COOLDOWN", .preparationAndRecovery: "RECOVERY",
        .mixedCardio: "CARDIO", .elliptical: "ELLIPTICAL", .stairClimbing: "STAIRS", .stairs: "STAIRS",
        .stepTraining: "STEP", .fitnessGaming: "FITNESS GAMING",
        .mindAndBody: "MIND & BODY", .taiChi: "TAI CHI",
        .martialArts: "MARTIAL ARTS", .wrestling: "WRESTLING", .fencing: "FENCING", .gymnastics: "GYMNASTICS",
        .squash: "SQUASH", .racquetball: "RACQUETBALL", .volleyball: "VOLLEYBALL", .handball: "HANDBALL",
        .baseball: "BASEBALL", .softball: "SOFTBALL", .americanFootball: "FOOTBALL", .australianFootball: "AUSSIE RULES",
        .rugby: "RUGBY", .hockey: "HOCKEY", .lacrosse: "LACROSSE", .cricket: "CRICKET", .discSports: "DISC",
        .archery: "ARCHERY", .bowling: "BOWLING", .equestrianSports: "HORSE RIDING",
        .fishing: "FISHING", .hunting: "HUNTING", .trackAndField: "TRACK", .swimBikeRun: "TRIATHLON",
        .handCycling: "HAND CYCLING", .wheelchairRunPace: "WHEELCHAIR RUN", .wheelchairWalkPace: "WHEELCHAIR",
        .play: "PLAY",
    ]

    /// 운동의 활동 칼로리 합 (없으면 0 이 아니라 nil)
    private static func activeCalories(of workout: HKWorkout) -> Int? {
        guard let sum = workout.statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity() else { return nil }
        let kcal = sum.doubleValue(for: .kilocalorie())
        return kcal > 0 ? Int(kcal.rounded()) : nil
    }

    /// 운동 구간(시작 ~ 끝)의 심박 평균 (BPM, 기록이 없으면 nil)
    private static func averageHeartRate(from start: Date, to end: Date) async -> Int? {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: [])
        let descriptor = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(type: HKQuantityType(.heartRate), predicate: predicate),
            options: .discreteAverage
        )
        // 심박 기록이 없으면 결과가 nil 이거나 "데이터 없음" 오류다 → 둘 다 nil
        let statistics: HKStatistics?
        do {
            statistics = try await descriptor.result(for: store)
        } catch {
            return nil
        }
        guard let average = statistics?.averageQuantity() else { return nil }
        let bpm = average.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
        return bpm > 0 ? Int(bpm.rounded()) : nil
    }

    /// 기준 시각(컷을 남긴 시각, 모르면 그날 끝)에 가까운 운동부터. 기준이 운동 중이면 거리 0.
    static func sortedByProximity(_ candidates: [Candidate], to reference: Date) -> [Candidate] {
        func distance(_ candidate: Candidate) -> TimeInterval {
            if candidate.start <= reference, reference <= candidate.end { return 0 }
            return min(abs(candidate.start.timeIntervalSince(reference)), abs(candidate.end.timeIntervalSince(reference)))
        }
        return candidates.sorted {
            let a = distance($0), b = distance($1)
            return a == b ? $0.start > $1.start : a < b
        }
    }
}

extension WorkoutCategory {
    /// Apple 건강 운동 종류 → DAYCUT 종목 (맞는 것이 없으면 nil)
    init?(healthActivity: HKWorkoutActivityType) {
        switch healthActivity {
        case .traditionalStrengthTraining, .functionalStrengthTraining: self = .gym
        case .running: self = .running
        case .tennis: self = .tennis
        case .yoga: self = .yoga
        case .pilates: self = .pilates
        case .barre: self = .ballet
        case .cycling: self = .cycling
        case .hiking: self = .hiking
        case .swimming: self = .swimming
        case .walking: self = .walking
        case .soccer: self = .soccer
        case .badminton: self = .badminton
        case .tableTennis: self = .tableTennis
        case .boxing, .kickboxing: self = .boxing
        case .golf: self = .golf
        case .pickleball: self = .pickleball
        case .climbing: self = .climbing
        case .basketball: self = .basketball
        case .crossTraining: self = .crossfit
        default: return nil
        }
    }
}
