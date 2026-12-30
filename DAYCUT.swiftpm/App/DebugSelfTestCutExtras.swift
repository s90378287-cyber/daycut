import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.2 스탬프 편집기의 한 줄 메모 · Apple 건강 운동 데이터 저장과 편집기 시작 값.
/// HealthKit 은 부르지 않는다 (불러온 값 대신 고정 값으로 저장 흐름만 확인한다).
extension DebugSelfTest {
    static func cutExtrasRoundTrip() async -> String? {
        let full = WorkoutMetrics(duration: 5400, activeCalories: 612, averageHeartRate: 148)
        // MARK: 편집기 시작 값 · 정리 규칙 (저장소 없이)
        let fresh = StampEditorSeed.newCut(replacing: nil)
        guard fresh.stamps.isEmpty, fresh.extras == .empty else { return "new cut should start with no stamps and no extras" }
        let messy = CutExtras(memo: "  하체 끝  ", metrics: WorkoutMetrics(), healthCategory: .running)
        guard messy.cleaned.memo == "하체 끝", messy.cleaned.metrics == nil, messy.stampMetrics == .empty else { return "extras cleaned" }
        guard CutExtras(metrics: full).stampMetrics == full else { return "extras stamp metrics" }
        guard WorkoutCut.limitedMemoInput(String(repeating: "가", count: 100)).count == WorkoutCut.memoLimit,
              WorkoutCut.limitedMemoInput("a\nb") == "a b"
        else { return "memo input limit" }

        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let today = CutDay.today()
            let stamps = [StampSelection(presetID: "frame.sportsData", tone: .white, position: .bottomLeading)]

            // 1) 새 컷 저장: 스탬프 + 메모 + 운동 데이터가 함께 저장되고, 종목이 없으면 건강 운동 종류로 채운다
            let first = try await store.save(CutDraft(
                day: today, source: .photo(solidImage(width: 300, height: 400, color: .systemTeal)), category: nil, stamps: stamps,
                extras: CutExtras(memo: " 하체 끝 ", metrics: full, healthCategory: .running)
            ))
            guard first.memo == "하체 끝", first.metrics == full, first.category == .running, first.stamps == stamps else {
                return "save with extras: memo \(first.memo ?? "nil") metrics \(String(describing: first.metrics)) category \(String(describing: first.category))"
            }
            let reopened = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard let loaded = reopened.cut(on: today), loaded.memo == "하체 끝", loaded.metrics == full else { return "extras not persisted" }

            // 2) 저장한 컷을 다시 열면 그 값 그대로 시작한다
            let editing = StampEditorSeed.editing(loaded)
            guard editing.stamps == stamps, editing.extras.memo == "하체 끝", editing.extras.metrics == full else { return "editing seed" }
            // 같은 날 컷을 바꾸는 새 컷: 스탬프는 비우고 메모 · 운동 데이터는 이어서 보여 준다
            let replacing = StampEditorSeed.newCut(replacing: loaded)
            guard replacing.stamps.isEmpty, replacing.extras.memo == "하체 끝", replacing.extras.metrics == full else { return "replacing seed" }

            // 3) 이미 고른 종목은 건강 운동 종류로 바꾸지 않는다 · 메모를 비우고 운동 데이터를 지우면 함께 지워진다
            try reopened.updateDetails(of: loaded, stamps: [], extras: CutExtras(memo: "  ", metrics: nil, healthCategory: .cycling))
            guard let cleared = reopened.cut(on: today), cleared.memo == nil, cleared.metrics == nil,
                  cleared.category == .running, cleared.stamps.isEmpty
            else { return "updateDetails clear" }
            try reopened.updateDetails(of: cleared, stamps: stamps, extras: CutExtras(memo: "다시", metrics: full))
            guard let refilled = CutStore(repository: try JSONCutRepository(rootURL: root)).cut(on: today),
                  refilled.memo == "다시", refilled.metrics == full, refilled.stamps == stamps
            else { return "updateDetails not persisted" }

            // 4) extras 없이(nil) 같은 날 다시 남기면 예전처럼 메모 · 운동 데이터가 남는다
            let kept = try await reopened.save(CutDraft(
                day: today, source: .photo(solidImage(width: 300, height: 400, color: .systemOrange)), category: nil, stamps: []
            ))
            guard kept.memo == "다시", kept.metrics == full else { return "retake without extras should keep memo · metrics" }
            // 편집기에서 지운 채 저장(빈 extras)하면 지워진다
            let wiped = try await reopened.save(CutDraft(
                day: today, source: .photo(solidImage(width: 300, height: 400, color: .systemPink)), category: nil, stamps: [],
                extras: .empty
            ))
            guard wiped.memo == nil, wiped.metrics == nil else { return "empty extras should clear memo · metrics" }
            return nil
        } catch {
            return "error \(error)"
        }
    }
}
#endif
