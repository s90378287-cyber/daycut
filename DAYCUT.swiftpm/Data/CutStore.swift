import Foundation
import Observation
import UIKit

/// 새 컷을 저장할 때 넘기는 내용.
struct CutDraft {
    enum Source {
        case photo(UIImage)
        /// 원본 영상 파일과 고른 구간 (초)
        case video(url: URL, start: Double, length: Double)
    }

    var day: CutDay
    var source: Source
    var category: WorkoutCategory?
    /// 붙인 스탬프들 (레이어 순서)
    var stamps: [StampSelection] = []
    /// 스탬프 편집기에서 함께 쓴 한 줄 메모 · Apple 건강 운동 데이터 (1.2).
    /// nil 이면 예전처럼 같은 날 이전 컷의 메모 · 운동 데이터를 그대로 남긴다.
    var extras: CutExtras? = nil
}

/// 화면이 쓰는 컷 기록 저장소 (`@Environment(CutStore.self)`).
///
/// - 하루에 한 컷. 같은 날 다시 저장하면 이전 컷과 그 파일을 바꾼다.
/// - 기록 파일을 읽지 못하면 기존 파일을 덮어쓰지 않도록 저장을 막고 안내한다.
@MainActor
@Observable
final class CutStore {
    private(set) var cuts: [WorkoutCut] = []
    /// 저장소를 열거나 읽지 못했을 때 사용자에게 보여 줄 안내
    private(set) var storageProblem: String?

    private let repository: CutRepository?

    init(repository: CutRepository?, openError: Error? = nil) {
        self.repository = repository
        guard let repository else {
            storageProblem = L10n.s("기기 저장 공간을 열지 못해서 기록을 저장할 수 없어요.")
            if let openError { print("[store] open failed: \(openError)") }
            return
        }
        do {
            cuts = try repository.loadAll().sorted { $0.day < $1.day }
        } catch {
            print("[store] load failed: \(error)")
            storageProblem = L10n.s("기록 파일을 읽지 못했어요. 기존 기록을 지키려고 새 기록 저장을 멈췄어요.")
        }
    }

    /// 앱 기본 저장소(`Documents/cuts`)로 만든다.
    static func makeDefault() -> CutStore {
        do {
            return CutStore(repository: try JSONCutRepository.makeDefault())
        } catch {
            return CutStore(repository: nil, openError: error)
        }
    }

    var canSave: Bool { repository != nil && storageProblem == nil }

    // MARK: - 읽기

    func cuts(in month: CutMonth) -> [WorkoutCut] {
        cuts.filter { $0.day.cutMonth == month }
    }

    func cut(on day: CutDay) -> WorkoutCut? {
        cuts.first { $0.day == day }
    }

    /// 그날이 이번 달 몇 번째 기록인지 (그날에 기록이 없으면 그날을 더한 순번)
    func countInMonth(upTo day: CutDay) -> Int {
        let earlier = cuts.filter { $0.day.cutMonth == day.cutMonth && $0.day < day }.count
        return earlier + 1
    }

    func fileURL(_ relativePath: String) -> URL? {
        repository?.fileURL(relativePath)
    }

    // MARK: - 쓰기

    enum StoreError: LocalizedError {
        case storageUnavailable
        case futureDay

        var errorDescription: String? {
            switch self {
            case .storageUnavailable: return L10n.s("지금은 기록을 저장할 수 없어요.")
            case .futureDay: return L10n.s("아직 오지 않은 날에는 남길 수 없어요.")
            }
        }
    }

    @discardableResult
    func save(_ draft: CutDraft) async throws -> WorkoutCut {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard draft.day <= CutDay.today() else { throw StoreError.futureDay }

        let id = UUID()
        let rootURL = repository.rootURL
        let month = draft.day.cutMonth
        let media: CutMedia
        switch draft.source {
        case .photo(let image):
            media = try await MediaImporter.importPhoto(image, id: id, month: month, rootURL: rootURL)
        case .video(let url, let start, let length):
            media = try await MediaImporter.importVideo(
                from: url, start: start, length: length, id: id, month: month, rootURL: rootURL
            )
        }

        let previous = cut(on: draft.day)
        let now = Date()
        let extras = draft.extras?.cleaned
        let cut = WorkoutCut(
            id: id,
            day: draft.day,
            media: media,
            // 종목을 고르지 않았으면 편집기에서 불러온 건강 운동 종류로 채운다
            category: draft.category ?? extras?.healthCategory,
            stamps: draft.stamps,
            // 편집기에서 쓴 메모 · 불러온 운동 데이터. 넘기지 않았으면(nil) 같은 날 다시 남겨도
            // 그날의 한 줄 메모 · Apple 건강 운동 데이터는 남긴다 (사진 · 영상만 바뀐다)
            memo: extras.map { $0.memo } ?? previous?.memo,
            metrics: extras.map { $0.metrics } ?? previous?.metrics,
            createdAt: previous?.createdAt ?? now,
            updatedAt: now
        )

        var updated = cuts.filter { $0.day != draft.day }
        updated.append(cut)
        updated.sort { $0.day < $1.day }
        do {
            try repository.saveAll(updated)
        } catch {
            MediaImporter.removeFiles(of: media, rootURL: rootURL)
            throw error
        }
        cuts = updated
        if let previous {
            MediaImporter.removeFiles(of: previous.media, rootURL: rootURL)
        }
        return cut
    }

    /// 이미 남긴 컷의 스탬프만 바꾼다 (사진 · 영상 파일은 그대로)
    func updateStamps(of cut: WorkoutCut, to stamps: [StampSelection]) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard let index = cuts.firstIndex(where: { $0.id == cut.id }) else { return }
        var updated = cuts
        updated[index].stamps = stamps
        updated[index].updatedAt = Date()
        try repository.saveAll(updated)
        cuts = updated
    }

    /// 이미 남긴 컷의 스탬프 · 한 줄 메모 · Apple 건강 운동 데이터를 한 번에 바꾼다 (스탬프 편집기의 [스탬프 저장]).
    /// 메모 · 운동 데이터는 `CutExtras.cleaned` 모양으로 저장하고, 종목은 비어 있을 때만 건강 운동 종류로 채운다.
    func updateDetails(of cut: WorkoutCut, stamps: [StampSelection], extras: CutExtras) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard let index = cuts.firstIndex(where: { $0.id == cut.id }) else { return }
        let cleaned = extras.cleaned
        var changed = cuts[index]
        changed.stamps = stamps
        changed.memo = cleaned.memo
        changed.metrics = cleaned.metrics
        changed.category = changed.category ?? cleaned.healthCategory
        guard changed != cuts[index] else { return }
        changed.updatedAt = Date()
        var updated = cuts
        updated[index] = changed
        try repository.saveAll(updated)
        cuts = updated
    }

    /// 이미 남긴 컷의 한 줄 메모만 바꾼다. 앞뒤 공백을 지우고 80자까지 남기며, 빈 글자면 메모를 지운다.
    func updateMemo(_ memo: String?, for cut: WorkoutCut) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard let index = cuts.firstIndex(where: { $0.id == cut.id }) else { return }
        let cleaned = WorkoutCut.cleanedMemo(memo)
        guard cuts[index].memo != cleaned else { return }
        var updated = cuts
        updated[index].memo = cleaned
        updated[index].updatedAt = Date()
        try repository.saveAll(updated)
        cuts = updated
    }

    /// 이미 남긴 컷의 종목만 바꾼다 (1.5 컷 상세의 종목 버튼). nil 이면 종목을 비운다.
    /// 사진 · 영상 · 스탬프 · 메모 · 운동 데이터는 그대로 둔다 — 날짜 + 종목 스탬프 · 프레임의 종목 글자는
    /// 그릴 때 `StampContext.category` 를 읽으므로 따로 고치지 않아도 새 종목으로 바뀐다.
    func updateCategory(_ category: WorkoutCategory?, for cut: WorkoutCut) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard let index = cuts.firstIndex(where: { $0.id == cut.id }) else { return }
        guard cuts[index].category != category else { return }
        var updated = cuts
        updated[index].category = category
        updated[index].updatedAt = Date()
        try repository.saveAll(updated)
        cuts = updated
    }

    /// Apple 건강에서 고른 운동 데이터를 컷에 저장한다 (nil · 빈 값이면 지운다).
    /// 종목을 아직 고르지 않은 컷이면 건강 운동 종류로 맞춘 종목(`category`)도 채운다 — 이미 고른 종목은 바꾸지 않는다.
    func updateHealthMetrics(_ metrics: WorkoutMetrics?, category: WorkoutCategory? = nil, for cut: WorkoutCut) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        guard let index = cuts.firstIndex(where: { $0.id == cut.id }) else { return }
        let cleaned = metrics?.cleaned
        let newCategory = cuts[index].category ?? category
        guard cuts[index].metrics != cleaned || cuts[index].category != newCategory else { return }
        var updated = cuts
        updated[index].metrics = cleaned
        updated[index].category = newCategory
        updated[index].updatedAt = Date()
        try repository.saveAll(updated)
        cuts = updated
    }

    func delete(_ cut: WorkoutCut) throws {
        guard canSave, let repository else { throw StoreError.storageUnavailable }
        let updated = cuts.filter { $0.id != cut.id }
        try repository.saveAll(updated)
        cuts = updated
        MediaImporter.removeFiles(of: cut.media, rootURL: repository.rootURL)
    }
}
