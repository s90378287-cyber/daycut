import Foundation
import UIKit

#if DEBUG
/// 자체 점검 (DEBUG 전용) — 1.1 위젯: 요약(`WidgetSnapshot`) 만들기 · 날짜가 바뀐 뒤 맞추기 · App Group 쓰기/읽기 · 썸네일 크기 · 위젯 주소.
/// App Group 대신 임시 UserDefaults 묶음 · 임시 폴더를 쓴다 (실제 위젯 요약 · 사용자 기록은 건드리지 않는다).
/// 위젯 화면 자체는 시뮬레이터에서 검사하지 않는다.
extension DebugSelfTest {
    static func widgetChecks() -> String? {
        let today = CutDay(year: 2026, month: 12, day: 27)
        func cut(_ day: Int, month: Int = 12, category: WorkoutCategory? = nil, memo: String? = nil) -> WorkoutCut {
            let media = CutMedia(
                kind: .photo, filePath: "x.jpg", thumbnailPath: "x-thumb.jpg",
                duration: 0, hasAudio: false, pixelWidth: 10, pixelHeight: 10
            )
            return WorkoutCut(day: CutDay(year: 2026, month: month, day: day), media: media, category: category, memo: memo)
        }

        // MARK: 요약 만들기
        let cuts = [cut(20, month: 11), cut(24), cut(25), cut(26), cut(27, category: .running, memo: "인터벌 5km")]
        let now = Date(timeIntervalSince1970: 1_798_000_000)
        let made = WidgetSync.makeSnapshot(cuts: cuts, today: today, now: now, language: "en", theme: AppTheme(mode: .light, accent: .sky))
        guard made.streakCurrent == 4, made.streakLongest == 4, made.todayRecorded,
              made.todayCategory == .running, made.todayMemo == "인터벌 5km", made.monthCount == 4,
              made.day == "2026-12-27", made.language == "en", made.updatedAt == now
        else { return "snapshot make: \(made)" }
        guard made.theme.mode == .light, made.theme.accent == .sky else { return "snapshot theme" }
        let notToday = WidgetSync.makeSnapshot(cuts: Array(cuts.dropLast()), today: today, now: now)
        guard !notToday.todayRecorded, notToday.todayCategory == nil, notToday.streakCurrent == 3, notToday.monthCount == 3 else {
            return "snapshot without today: \(notToday)"
        }

        // MARK: JSON 키 (위젯 · 앱이 같은 이름을 읽는다)
        guard let json = try? WidgetSnapshotStore.makeEncoder().encode(made),
              let text = String(data: json, encoding: .utf8)
        else { return "snapshot encode" }
        for key in ["streakCurrent", "streakLongest", "todayRecorded", "todayCategory", "todayMemo", "monthCount", "updatedAt"] where !text.contains("\"\(key)\"") {
            return "snapshot json key \(key)"
        }

        // MARK: 앱을 열지 않은 채 날짜가 바뀌었을 때
        guard made.adjusted(to: today) == made else { return "adjust same day" }
        let nextDay = made.adjusted(to: CutDay(year: 2026, month: 12, day: 28))
        guard !nextDay.todayRecorded, nextDay.todayCategory == nil, nextDay.todayMemo == nil, nextDay.todayThumbnailFile == nil,
              nextDay.streakCurrent == 4, nextDay.monthCount == 4, nextDay.day == "2026-12-28"
        else { return "adjust next day: \(nextDay)" }
        guard notToday.adjusted(to: CutDay(year: 2026, month: 12, day: 28)).streakCurrent == 0 else { return "adjust next day without cut" }
        guard made.adjusted(to: CutDay(year: 2026, month: 12, day: 29)).streakCurrent == 0 else { return "adjust two days later" }
        let newMonth = WidgetSync.makeSnapshot(cuts: cuts, today: CutDay(year: 2026, month: 12, day: 31), now: now)
        guard newMonth.adjusted(to: CutDay(year: 2027, month: 1, day: 1)).monthCount == 0 else { return "adjust new month" }

        // MARK: App Group 쓰기 · 읽기 (임시 묶음 · 폴더) + 썸네일 600px · 100KB
        let suite = "daycut.selftest.widget.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suite) else { return "temp defaults" }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("widget-selftest-\(UUID().uuidString)", isDirectory: true)
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: folder)
        }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            return "temp folder: \(error)"
        }
        let store = WidgetSnapshotStore(defaults: defaults, directory: folder)
        guard store.read() == nil else { return "empty store should read nil" }

        // 큰 사진(1600×1200, 무늬가 많아 용량이 큰 그림)을 원본 썸네일 자리에 둔다
        let source = folder.appendingPathComponent("source.jpg")
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let big = UIGraphicsImageRenderer(size: CGSize(width: 1600, height: 1200), format: format).image { context in
            for x in stride(from: 0, to: 1600, by: 8) {
                for y in stride(from: 0, to: 1200, by: 8) {
                    UIColor(hue: CGFloat((x * 7 + y * 13) % 360) / 360, saturation: 0.8, brightness: CGFloat((x + y) % 100) / 100 + 0.2, alpha: 1).setFill()
                    context.fill(CGRect(x: x, y: y, width: 8, height: 8))
                }
            }
        }
        guard let bigData = big.jpegData(compressionQuality: 1), (try? bigData.write(to: source)) != nil else { return "source image" }

        let written = WidgetSync.write(made, thumbnailSource: source, to: store)
        guard written.todayThumbnailFile == WidgetSnapshot.thumbnailFileName,
              let thumbURL = store.thumbnailURL(for: written),
              let thumbData = try? Data(contentsOf: thumbURL),
              let thumb = UIImage(data: thumbData)
        else { return "thumbnail not written" }
        let longSide = max(thumb.size.width * thumb.scale, thumb.size.height * thumb.scale)
        guard longSide <= WidgetSync.thumbnailMaxLongSide, longSide >= 120, thumbData.count <= WidgetSync.thumbnailMaxBytes else {
            return "thumbnail size \(Int(longSide))px \(thumbData.count) bytes"
        }
        guard store.read() == written else { return "snapshot read back" }

        // 오늘 컷이 없어지면 썸네일을 지운다
        let cleared = WidgetSync.write(notToday, thumbnailSource: source, to: store)
        guard cleared.todayThumbnailFile == nil, !FileManager.default.fileExists(atPath: thumbURL.path), store.read() == cleared else {
            return "thumbnail should be removed without today's cut"
        }
        // 원본을 못 읽어도 요약은 쓴다 (썸네일만 없음)
        let missing = WidgetSync.write(made, thumbnailSource: folder.appendingPathComponent("none.jpg"), to: store)
        guard missing.todayRecorded, missing.todayThumbnailFile == nil, store.read() == missing else { return "missing thumbnail source" }

        // MARK: 위젯 주소
        guard DaycutLink(url: URL(string: "daycut://add")!) == .add,
              DaycutLink(url: URL(string: "DAYCUT://Today")!) == .today,
              DaycutLink(url: URL(string: "daycut://unknown")!) == nil,
              DaycutLink(url: URL(string: "https://add")!) == nil,
              DaycutLink.add.url.absoluteString == "daycut://add"
        else { return "deep links" }
        return nil
    }
}
#endif
