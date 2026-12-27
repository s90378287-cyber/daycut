import Combine
import SwiftUI
import UIKit
import WidgetKit

/// 위젯 요약(`WidgetSnapshot`)을 만들어 App Group 에 쓰고 위젯을 다시 그리게 한다 (앱 전용).
/// 저장 · 삭제 · 메모/스탬프 수정 뒤(컷 목록이 바뀔 때), 앱이 활성화될 때, 날짜가 바뀔 때, 테마 · 언어가 바뀔 때 부른다.
enum WidgetSync {
    /// 위젯 썸네일: 긴 변 600px 이하 · 100KB 이하 JPEG
    static let thumbnailMaxLongSide: CGFloat = 600
    static let thumbnailMaxBytes = 100_000

    /// 컷 목록으로 요약을 만든다 (썸네일 파일 이름은 `write` 가 채운다)
    static func makeSnapshot(
        cuts: [WorkoutCut],
        today: CutDay = .today(),
        now: Date = Date(),
        language: String = L10n.language,
        theme: AppTheme = ThemeStore.shared.theme
    ) -> WidgetSnapshot {
        let streak = StreakCalculator.summary(days: Set(cuts.map(\.day)), today: today)
        let todayCut = cuts.first { $0.day == today }
        var snapshot = WidgetSnapshot.empty(today: today, now: now)
        snapshot.streakCurrent = streak.current
        snapshot.streakLongest = streak.longest
        snapshot.todayRecorded = todayCut != nil
        snapshot.todayCategory = todayCut?.category
        snapshot.todayMemo = todayCut?.memo
        snapshot.monthCount = cuts.filter { $0.day.cutMonth == today.cutMonth && $0.day <= today }.count
        snapshot.language = language
        snapshot.setTheme(theme)
        return snapshot
    }

    /// 요약을 쓰고, 오늘 컷 썸네일이 있으면 줄여서 `today-thumb.jpg` 로 복사한다 (없으면 지운다).
    /// 실제로 쓴 요약을 돌려준다 (썸네일을 못 만들면 `todayThumbnailFile` = nil).
    @discardableResult
    static func write(_ snapshot: WidgetSnapshot, thumbnailSource: URL?, to store: WidgetSnapshotStore) -> WidgetSnapshot {
        var snapshot = snapshot
        snapshot.todayThumbnailFile = nil
        if let target = store.thumbnailURL {
            if snapshot.todayRecorded, let source = thumbnailSource, let data = thumbnailJPEG(from: source) {
                do {
                    try data.write(to: target, options: .atomic)
                    snapshot.todayThumbnailFile = WidgetSnapshot.thumbnailFileName
                } catch {
                    print("[widget] thumbnail write failed: \(error)")
                    try? FileManager.default.removeItem(at: target)
                }
            } else {
                try? FileManager.default.removeItem(at: target)
            }
        }
        store.writeSnapshot(snapshot)
        return snapshot
    }

    /// 썸네일 JPEG: 긴 변을 600px 이하로 줄이고, 100KB 를 넘으면 화질 · 크기를 낮춘다.
    static func thumbnailJPEG(from source: URL) -> Data? {
        guard let image = UIImage(contentsOfFile: source.path), image.size.width > 0, image.size.height > 0 else { return nil }
        var longSide = min(thumbnailMaxLongSide, max(image.size.width, image.size.height))
        while longSide >= 120 {
            let resized = resized(image, maxLongSide: longSide)
            for quality in stride(from: 0.8, through: 0.4, by: -0.1) {
                if let data = resized.jpegData(compressionQuality: quality), data.count <= thumbnailMaxBytes {
                    return data
                }
            }
            longSide *= 0.75
        }
        return nil
    }

    private static func resized(_ image: UIImage, maxLongSide: CGFloat) -> UIImage {
        let longSide = max(image.size.width, image.size.height)
        let ratio = min(1, maxLongSide / longSide)
        let size = CGSize(width: (image.size.width * ratio).rounded(), height: (image.size.height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }

    /// 앱 저장소 기준으로 요약 · 썸네일을 다시 쓰고 위젯을 다시 그린다 (파일 일은 메인 스레드 밖에서).
    @MainActor
    static func update(from store: CutStore) {
        let today = CutDay.today()
        let snapshot = makeSnapshot(cuts: store.cuts, today: today)
        let thumbnailSource = store.cut(on: today).flatMap { store.fileURL($0.media.thumbnailPath) }
        Task.detached(priority: .utility) {
            WidgetSync.write(snapshot, thumbnailSource: thumbnailSource, to: .shared)
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}

/// 앱 화면에 붙여 위젯 요약을 제때 다시 쓴다 (`DaycutApp`).
struct WidgetSyncModifier: ViewModifier {
    @Environment(CutStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue
    @State private var today = CutDay.today()

    /// 이 값이 바뀌면 다시 쓴다: 컷(저장 · 삭제 · 메모 · 스탬프 · 종목) · 테마 · 언어 · 날짜
    private struct Key: Equatable {
        let cuts: [WorkoutCut]
        let theme: AppTheme
        let language: String
        let today: CutDay
    }

    func body(content: Content) -> some View {
        content
            .task(id: Key(cuts: store.cuts, theme: ThemeStore.shared.theme, language: languageRaw, today: today)) {
                WidgetSync.update(from: store)
            }
            .onChange(of: scenePhase) { _, phase in
                guard phase == .active else { return }
                if today != CutDay.today() {
                    today = CutDay.today()   // 바뀐 날짜로 위 task 가 다시 쓴다
                } else {
                    WidgetSync.update(from: store)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
                today = CutDay.today()
            }
    }
}
