import Foundation
import Observation

/// 월간 결산 영상 만들기 · 사진첩 저장을 화면 스레드(메인 액터) 밖에서 돌린다.
///
/// - 무거운 일(정지 화면 → 영상, 합성, 인코딩, 사진첩 저장)은 모두 `Task.detached` 에서 하고,
///   화면 쪽에는 단계 · 진행률만 넘겨 준다. 그동안 진행 표시 · 취소 버튼 · 닫기는 그대로 눌린다.
/// - 취소하면 만들던 작업(`AVAssetExportSession.cancelExport` 포함)을 멈추고 `CancellationError` 를 던진다.
@MainActor
@Observable
final class RecapExportJob {
    enum Phase: Equatable {
        case idle
        /// 영상 만드는 중 (컷 수)
        case making(cutCount: Int)
        /// 사진첩에 저장하는 중
        case saving
    }

    private(set) var phase: Phase = .idle
    /// 인코딩 진행률(0~1). 클립을 준비하는 동안은 nil.
    private(set) var fraction: Double?

    @ObservationIgnored private var cancelCurrent: (() -> Void)?

    var isBusy: Bool { phase != .idle }

    /// 기간 리캡(월간 · 주간 · 2주) 영상을 만든다. 취소되면 `CancellationError`.
    func makeRecap(
        period: RecapPeriod,
        items: [StoryExporter.RecapItem],
        settings: StoryExporter.RecapSettings,
        quality: StoryExporter.RecapQuality
    ) async throws -> StoryExporter.Output {
        begin(.making(cutCount: items.count))
        defer { end() }
        let reporter = progressReporter()
        let work = Task.detached(priority: .userInitiated) {
            try await StoryExporter.exportRecap(
                period: period, items: items, settings: settings, quality: quality, progress: reporter
            )
        }
        cancelCurrent = { work.cancel() }
        do {
            let output = try await work.value
            if work.isCancelled {
                try? FileManager.default.removeItem(at: output.url)
                throw CancellationError()
            }
            return output
        } catch {
            // 단계 이름을 붙인 오류로 바뀌어 올라와도, 취소였으면 취소로 알린다
            if work.isCancelled { throw CancellationError() }
            throw error
        }
    }

    /// 만든 영상을 사진첩에 저장한다 (추가 전용 권한).
    func saveToPhotos(_ output: StoryExporter.Output) async throws {
        begin(.saving)
        defer { end() }
        let url = output.url
        let isVideo = output.isVideo
        try await Task.detached(priority: .userInitiated) {
            try await PhotoLibrarySaver.save(url, isVideo: isVideo)
        }.value
    }

    /// 지금 하고 있는 일을 멈춘다 (없으면 아무 일도 하지 않는다)
    func cancel() {
        cancelCurrent?()
    }

    // MARK: - 내부

    private func begin(_ phase: Phase) {
        cancelCurrent?()
        self.phase = phase
        fraction = nil
    }

    private func end() {
        phase = .idle
        fraction = nil
        cancelCurrent = nil
    }

    /// 백그라운드에서 불리는 진행률 알림 → 메인 액터에서 1% 단위로만 화면을 고친다
    private func progressReporter() -> @Sendable (Double) -> Void {
        { [weak self] value in
            Task { @MainActor in self?.report(value) }
        }
    }

    private func report(_ value: Double) {
        guard case .making = phase else { return }
        let rounded = (min(max(value, 0), 1) * 100).rounded() / 100
        if rounded != fraction { fraction = rounded }
    }
}
