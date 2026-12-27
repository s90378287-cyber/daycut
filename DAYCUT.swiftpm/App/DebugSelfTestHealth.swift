import Foundation
import HealthKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.2 Apple 건강 운동 데이터: 저장 형식(Codable 왕복 · 예전 파일) · 값 정리 · 한 줄 표시 ·
/// 건강 운동 종류 → 종목 · 가까운 순 정렬. HealthKit 권한 요청 · 조회는 하지 않는다 (시뮬레이터에서 검증하지 않는다).
extension DebugSelfTest {
    static func healthChecks() -> String? {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        // MARK: WorkoutMetrics Codable 왕복 (빈 칸은 쓰지 않는다)
        let full = WorkoutMetrics(duration: 5400, activeCalories: 612, averageHeartRate: 148)
        guard let fullData = try? encoder.encode(full),
              let fullBack = try? decoder.decode(WorkoutMetrics.self, from: fullData), fullBack == full
        else { return "metrics round trip" }
        let partial = WorkoutMetrics(activeCalories: 300)
        guard let partialData = try? encoder.encode(partial),
              String(data: partialData, encoding: .utf8) == #"{"activeCalories":300}"#,
              (try? decoder.decode(WorkoutMetrics.self, from: partialData)) == partial
        else { return "partial metrics json: \(String(data: (try? encoder.encode(partial)) ?? Data(), encoding: .utf8) ?? "-")" }

        // MARK: 값 정리 (0 이하 → 없음, 전부 없으면 nil)
        guard WorkoutMetrics(duration: 0, activeCalories: 0, averageHeartRate: 0).cleaned == nil,
              WorkoutMetrics.empty.cleaned == nil,
              WorkoutMetrics(duration: 1800, activeCalories: 0).cleaned == WorkoutMetrics(duration: 1800),
              full.cleaned == full
        else { return "metrics cleaned" }

        // MARK: WorkoutCut 저장 형식: 1.1 파일(metrics 없음) 그대로 읽힘 · 있으면 왕복 · 없으면 키를 쓰지 않음
        let media = #"{"kind":"photo","filePath":"2026-12/a.jpg","thumbnailPath":"2026-12/a-thumb.jpg","duration":0,"hasAudio":false,"pixelWidth":10,"pixelHeight":10}"#
        let oldCut = Data(#"{"id":"0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0","day":"2026-12-17","media":\#(media),"stamps":[],"memo":"하체","createdAt":"2026-12-17T01:00:00Z","updatedAt":"2026-12-17T01:00:00Z"}"#.utf8)
        guard var cut = try? decoder.decode(WorkoutCut.self, from: oldCut), cut.metrics == nil, cut.memo == "하체" else {
            return "1.1 cut without metrics should decode"
        }
        guard let plain = try? encoder.encode(cut), !(String(data: plain, encoding: .utf8) ?? "").contains("metrics") else {
            return "cut without metrics should not write a metrics key"
        }
        guard cut.stampMetrics == .empty else { return "stamp metrics default" }
        cut.metrics = full
        guard let withData = try? encoder.encode(cut),
              let back = try? decoder.decode(WorkoutCut.self, from: withData),
              back.metrics == full, back == cut, back.stampMetrics == full
        else { return "cut metrics round trip" }
        // 깨진 metrics 값은 metrics 만 비우고 컷은 읽는다
        let brokenMetrics = Data(#"{"id":"0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0","day":"2026-12-17","media":\#(media),"stamps":[],"metrics":"oops","createdAt":"2026-12-17T01:00:00Z","updatedAt":"2026-12-17T01:00:00Z"}"#.utf8)
        guard let broken = try? decoder.decode(WorkoutCut.self, from: brokenMetrics), broken.metrics == nil else {
            return "broken metrics should not break the cut"
        }

        // MARK: 컷 상세 한 줄 (ko · en)
        let saved = L10n.overrideLanguage
        defer { L10n.overrideLanguage = saved }
        L10n.overrideLanguage = "ko"
        let koLine = full.summaryLine ?? ""
        guard koLine.contains("612 kcal"), koLine.contains("평균 148 BPM"), koLine.contains("1"), koLine.contains(" · ") else {
            return "summary ko: \(koLine)"
        }
        L10n.overrideLanguage = "en"
        let enLine = full.summaryLine ?? ""
        guard enLine.contains("612 kcal"), enLine.contains("avg 148 BPM"), !enLine.contains("평균") else { return "summary en: \(enLine)" }
        guard WorkoutMetrics.empty.summaryLine == nil, partial.summaryLine == "300 kcal" else { return "summary partial" }

        // MARK: 건강 운동 종류 → 종목 (맞지 않으면 nil)
        let mapping: [(HKWorkoutActivityType, WorkoutCategory?)] = [
            (.traditionalStrengthTraining, .gym), (.running, .running), (.tennis, .tennis), (.yoga, .yoga),
            (.pilates, .pilates), (.barre, .pilates), (.cycling, .cycling), (.hiking, .hiking), (.swimming, .swimming),
            (.walking, .walking), (.pickleball, .pickleball), (.archery, nil), (.other, nil),
        ]
        for (activity, expected) in mapping where WorkoutCategory(healthActivity: activity) != expected {
            return "activity mapping \(activity.rawValue)"
        }

        // MARK: 가까운 순 (기준 시각이 운동 중이면 맨 앞)
        let base = Date(timeIntervalSince1970: 1_798_000_000)
        func candidate(_ startMinutes: Double, _ endMinutes: Double) -> HealthWorkoutImporter.Candidate {
            HealthWorkoutImporter.Candidate(
                id: UUID(), start: base.addingTimeInterval(startMinutes * 60), end: base.addingTimeInterval(endMinutes * 60),
                category: nil, metrics: .empty, sourceName: nil
            )
        }
        let morning = candidate(-300, -240)   // 5시간 전
        let during = candidate(-20, 30)       // 기준 시각을 품은 운동
        let evening = candidate(120, 180)     // 2시간 뒤
        let sorted = HealthWorkoutImporter.sortedByProximity([morning, evening, during], to: base)
        guard sorted.map(\.id) == [during.id, evening.id, morning.id] else { return "proximity order" }
        return nil
    }
}
#endif
