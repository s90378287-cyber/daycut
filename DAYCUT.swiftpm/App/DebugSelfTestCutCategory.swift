#if DEBUG
import UIKit

/// 1.5 컷 상세에서 종목 바꾸기 (`CutStore.updateCategory`) 자체 점검.
extension DebugSelfTest {
    static func cutCategoryUpdateRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let day = CutDay.today()
            let stamps = [
                StampSelection(presetID: "date.sport", tone: .white, position: .bottomLeading),
                StampSelection(presetID: "en.done", tone: .black, position: .topTrailing),
            ]
            let cut = try await store.save(CutDraft(
                day: day, source: .photo(solidImage(width: 300, height: 400, color: .systemTeal)), category: .gym,
                stamps: stamps, extras: CutExtras(memo: "종목 점검", metrics: nil)
            ))
            guard cut.category == .gym else { return "saved category \(String(describing: cut.category))" }

            // 1) 헬스 → 테니스: 다시 열어도 테니스, 사진 · 스탬프 · 메모 · 만든 시각은 그대로
            try store.updateCategory(.tennis, for: cut)
            guard store.cut(on: day)?.category == .tennis else { return "category not updated in memory" }
            let reopened = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard let changed = reopened.cut(on: day) else { return "cut missing after reopen" }
            guard changed.category == .tennis else { return "category not persisted: \(String(describing: changed.category))" }
            // (JSON 날짜는 초 단위라 1초 안쪽이면 같다고 본다)
            guard changed.id == cut.id, changed.media == cut.media, changed.stamps == stamps,
                  changed.memo == "종목 점검", abs(changed.createdAt.timeIntervalSince(cut.createdAt)) < 1
            else { return "category update changed other fields" }
            guard changed.updatedAt.timeIntervalSince(cut.updatedAt) > -1 else { return "updatedAt went back" }

            // 2) 같은 종목이면 아무것도 쓰지 않는다 (updatedAt 그대로)
            let before = reopened.cut(on: day)?.updatedAt
            try reopened.updateCategory(.tennis, for: changed)
            guard reopened.cut(on: day)?.updatedAt == before else { return "same category should be a no-op" }

            // 3) 날짜 + 종목 스탬프는 컷의 종목을 그릴 때 읽는다 → 바꾼 종목으로 다시 그려진다
            func context(_ category: WorkoutCategory?) -> StampContext {
                StampContext(day: day, countInMonth: 1, category: category)
            }
            let size = CGSize(width: 360, height: 640)
            guard let gymBlock = StampRenderer.block(for: stamps[0], context: context(.gym), scale: 1),
                  let tennisBlock = StampRenderer.block(for: stamps[0], context: context(changed.category), scale: 1)
            else { return "date+sport block missing" }
            guard gymBlock.size.width != tennisBlock.size.width else {
                return "date+sport stamp did not follow the new category (\(gymBlock.size) vs \(tennisBlock.size))"
            }
            let gymOverlay = StampRenderer.overlayImage(stamps, context: context(.gym), canvasSize: size).pngData()
            let tennisOverlay = StampRenderer.overlayImage(stamps, context: context(changed.category), canvasSize: size).pngData()
            guard gymOverlay != nil, gymOverlay != tennisOverlay else { return "overlay not redrawn for new category" }

            // 4) nil → 종목 빼기 (날짜 + 종목 스탬프는 종목 없음 = WORKOUT 로 그려진다)
            try reopened.updateCategory(nil, for: changed)
            guard CutStore(repository: try JSONCutRepository(rootURL: root)).cut(on: day)?.category == nil else {
                return "clearing category not persisted"
            }
            guard StampRenderer.block(for: stamps[0], context: context(nil), scale: 1) != nil else { return "no-category date+sport block" }

            // 5) 저장소를 쓸 수 없으면 바꾸지 않고 알린다
            let broken = CutStore(repository: nil)
            do {
                try broken.updateCategory(.running, for: changed)
                return "update without storage should throw"
            } catch CutStore.StoreError.storageUnavailable {
                // 기대한 결과
            }
            return nil
        } catch {
            return "error \(error)"
        }
    }
}
#endif
