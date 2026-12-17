import AVFoundation
import Foundation
import UIKit

#if DEBUG
/// GitHub Actions 에서 실제 iOS 시뮬레이터로 저장 · 영상 자르기를 점검하는 자체 테스트 (DEBUG 전용).
///
/// 실행 인자 `-runSelfTest YES` 로 앱을 켜면 임시 폴더에 점검용 저장소를 따로 만들어
/// 날짜 계산 · 스탬프 글자 · 구간 계산 · 스탬프 그림 → 사진 저장/다시 열기/바꾸기/삭제 → 영상 1~3초 자르기(회전 포함)
/// → 깨진 기록 파일 보호 → 스탬프 바꾸기 → 9:16 사진/영상 카드 → 월간 결산 영상(`DebugSelfTestStory.swift`) 을 확인하고 "SELFTEST PASS" 또는 "SELFTEST FAIL …" 을 출력한 뒤 앱을 끝낸다.
///
/// 사용자의 실제 기록(`Documents/cuts`)은 건드리지 않는다. 점검용 사진 · 영상은 코드로 만든 단색 그림이고,
/// 임시 폴더에만 두었다가 끝나면 지운다. 화면 기록에는 나오지 않는다.
@MainActor
enum DebugSelfTest {
    static func runIfRequested() {
        guard UserDefaults.standard.bool(forKey: "runSelfTest") else { return }
        Task { @MainActor in
            let failure = await runAll()
            if let failure {
                print("SELFTEST FAIL \(failure)")
                exit(1)
            }
            print("SELFTEST PASS")
            exit(0)
        }
    }

    /// 모든 점검을 끝까지 돌리고 실패한 것을 모두 모아 돌려준다 (CI 한 번에 실패를 다 보기 위해).
    private static func runAll() async -> String? {
        var failures: [String] = []
        func record(_ name: String, _ reason: String?) {
            if let reason {
                print("[selftest] \(name) FAIL \(reason)")
                failures.append("[\(name)] \(reason)")
            } else {
                print("[selftest] \(name) ok")
            }
        }

        let syncChecks: [(String, () -> String?)] = [
            ("dates", dateChecks),
            ("stamps", stampChecks),
            ("trim", trimMathChecks),
            ("stampRender", stampRenderChecks),
            ("stickerRender", stickerRenderChecks),
            ("theme", themeChecks),
        ]
        for (name, check) in syncChecks {
            record(name, check())
        }

        let asyncChecks: [(String, () async -> String?)] = [
            ("photo", photoRoundTrip),
            ("video", videoTrimRoundTrip),
            ("corrupt", corruptIndexIsProtected),
            ("stampUpdate", stampUpdateRoundTrip),
            ("photoCard", photoCardExport),
            ("videoCard", videoCardExport),
            ("recap", recapExport),
        ]
        for (name, check) in asyncChecks {
            record(name, await check())
        }
        return failures.isEmpty ? nil : failures.joined(separator: " | ")
    }

    // MARK: - 날짜 · 스탬프 · 구간 계산

    private static func dateChecks() -> String? {
        let day = CutDay(year: 2026, month: 12, day: 17)
        guard day.key == "2026-12-17" else { return "key \(day.key)" }
        guard CutDay(key: "2026-12-17") == day else { return "parse" }
        guard CutDay(key: "2026-13-01") == nil else { return "invalid month parsed" }
        guard CutDay(date: day.date()) == day else { return "date round trip" }
        guard day.weekday() == 5 else { return "2026-12-17 weekday \(day.weekday()) (expected 5 = THU)" }
        guard day.cutMonth.key == "2026-12", day.cutMonth.title == "2026.12" else { return "month key/title" }
        guard day.cutMonth.adding(months: 1) == CutMonth(year: 2027, month: 1) else { return "next month across year" }
        guard CutMonth(year: 2027, month: 1).adding(months: -1) == CutMonth(year: 2026, month: 12) else { return "previous month" }
        guard CutMonth(year: 2028, month: 2).numberOfDays() == 29 else { return "leap February" }
        guard CutMonth(year: 2026, month: 12).days.count == 31 else { return "December days" }
        guard CutDay(year: 2026, month: 12, day: 1) < day else { return "ordering" }

        // JSON 에는 "yyyy-MM-dd" 문자열로 들어간다
        guard let data = try? JSONEncoder().encode([day]),
              String(data: data, encoding: .utf8) == "[\"2026-12-17\"]"
        else { return "json encoding" }
        guard (try? JSONDecoder().decode([CutDay].self, from: data)) == [day] else { return "json decoding" }
        return nil
    }

    private static func stampChecks() -> String? {
        let ids = StampPreset.all.map(\.id)
        guard Set(ids).count == ids.count else { return "duplicate preset id" }
        guard StampPreset.korean.count == 10, StampPreset.english.count == 10 else { return "text preset counts" }
        guard StampPreset.graphic.count == GraphicSticker.allCases.count, StampPreset.graphic.count >= 10 else { return "graphic count" }
        guard StampPreset.sport.count == 12, WorkoutCategory.sports.count == 12 else { return "sport sticker count \(StampPreset.sport.count)" }
        // 이미 저장된 컷이 쓰는 id 는 그대로 있어야 한다
        let legacy = ["ko.done", "ko.ounwan", "ko.finished", "ko.sweat", "ko.monthCount", "ko.didIt", "ko.plusOne",
                      "en.done", "en.today", "en.dayCount", "en.moveMore", "en.noZeroDay", "en.progress", "en.daycut",
                      "date.only", "date.sport"]
        for id in legacy where StampPreset.preset(id: id) == nil {
            return "legacy preset \(id) missing"
        }
        for category in WorkoutCategory.sports {
            guard let preset = StampPreset.preset(id: "sport.\(category.rawValue)"), preset.isSticker, preset.group == .sport else {
                return "sport sticker \(category.rawValue)"
            }
        }
        guard StampPreset.graphic.allSatisfy({ $0.isSticker && $0.group == .graphic }) else { return "graphic group" }
        guard !StampPreset.korean.contains(where: \.isSticker), !StampPreset.dateSport.contains(where: \.isSticker) else { return "text marked sticker" }

        let context = StampContext(day: CutDay(year: 2026, month: 12, day: 17), countInMonth: 12, category: .tennis)
        let expected: [String: String] = [
            "ko.todayCut": "오늘의 컷",
            "ko.ounwan": "오운완.",
            "ko.oneStep": "오늘도 한 걸음",
            "ko.archive": "꾸준함의 기록",
            "ko.done": "오늘도 완료",
            "ko.monthCount": "이번 달 12번째",
            "ko.plusOne": "꾸준함 +1",
            "en.done": "done.",
            "en.stillMoving": "still moving.",
            "en.afterSweat": "after sweat.",
            "en.keepGoing": "keep going.",
            "en.dayCount": "day 12",
            "en.noZeroDay": "no zero day",
            "en.progress": "12 / 17",
            "en.daycut": "daycut.",
            "date.sport": "2026.12.17 THU",
            "date.only": "2026.12.17 THU",
            "date.ko": "12월 17일",
            "date.enShort": "DEC 17",
            "date.enWeekday": "THU, DEC 17",
            "gfx.battery": "1%",
            "gfx.complete": "100%",
            "sport.tennis": "TENNIS",
        ]
        for (id, text) in expected {
            guard let preset = StampPreset.preset(id: id) else { return "missing preset \(id)" }
            let actual = preset.text(for: context)
            guard actual == text else { return "\(id): '\(actual)' != '\(text)'" }
        }
        let first = StampContext(day: CutDay(year: 2026, month: 12, day: 3), countInMonth: 1, category: nil)
        guard StampPreset.preset(id: "en.progress")?.text(for: first) == "01 / 03" else { return "progress zero padding" }
        guard StampFormat.caption(countInMonth: 12) == "// 012" else { return "caption \(StampFormat.caption(countInMonth: 12))" }
        guard StampPreset.preset(id: "date.sport")?.showsSportIcon == true else { return "date.sport icon" }
        guard StampPreset.preset(id: "date.only")?.showsSportIcon == false else { return "date.only must not show icon" }
        // 날짜는 기록하는 그날 (다른 날이면 글자도 바뀐다)
        let otherDay = StampContext(day: CutDay(year: 2027, month: 1, day: 4), countInMonth: 1, category: .running)
        guard StampPreset.preset(id: "date.only")?.text(for: otherDay) == "2027.01.04 MON" else { return "date.only follows record day" }
        guard StampPreset.preset(id: "date.enShort")?.text(for: otherDay) == "JAN 4" else { return "date.enShort follows record day" }
        let friday = StampContext(day: CutDay(year: 2026, month: 12, day: 18), countInMonth: 1, category: nil)
        guard StampPreset.preset(id: "date.ko")?.text(for: friday) == "12월 18일",
              StampPreset.preset(id: "date.enWeekday")?.text(for: friday) == "FRI, DEC 18"
        else { return "Korean/English date for 12/18" }
        // 종목 탭은 그날 고른 종목 스티커를 맨 앞에
        let boxing = StampContext(day: friday.day, countInMonth: 1, category: .boxing)
        guard StampPreset.presets(in: .sport, context: boxing).first?.id == "sport.boxing" else { return "chosen sport first" }
        guard StampPreset.presets(in: .sport, context: friday).count == 12 else { return "sport tab count" }
        return nil
    }

    private static func trimMathChecks() -> String? {
        guard TrimMath.lengthOptions(forDuration: 10) == [1, 2, 3] else { return "options 10s" }
        guard TrimMath.lengthOptions(forDuration: 2.5) == [1, 2] else { return "options 2.5s" }
        guard TrimMath.lengthOptions(forDuration: 0.6).isEmpty else { return "options 0.6s" }
        guard TrimMath.defaultLength(forDuration: 10) == 2 else { return "default 10s" }
        guard TrimMath.defaultLength(forDuration: 1.5) == 1 else { return "default 1.5s" }
        guard abs(TrimMath.defaultLength(forDuration: 0.6) - 0.6) < 0.001 else { return "default 0.6s" }
        guard TrimMath.clampedStart(9, length: 3, duration: 10) == 7 else { return "clamp end" }
        guard TrimMath.clampedStart(-1, length: 3, duration: 10) == 0 else { return "clamp start" }
        return nil
    }

    // MARK: - 사진 저장 · 다시 열기 · 바꾸기 · 삭제

    private static func photoRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard store.canSave, store.cuts.isEmpty else { return "fresh store not empty or not writable" }

            let today = CutDay.today()
            // 1) 저장 (긴 변 3000px 사진 → 2400px 이하로 줄어야 한다)
            let first = try await store.save(CutDraft(
                day: today, source: .photo(solidImage(width: 2250, height: 3000, color: .systemTeal)),
                category: .running, stamp: StampSelection.default
            ))
            guard first.media.kind == .photo else { return "kind" }
            guard max(first.media.pixelWidth, first.media.pixelHeight) <= 2400 else {
                return "photo not resized: \(first.media.pixelWidth)x\(first.media.pixelHeight)"
            }
            guard first.media.filePath.hasPrefix(today.cutMonth.key + "/") else { return "month folder \(first.media.filePath)" }
            guard exists(root, first.media.filePath), exists(root, first.media.thumbnailPath) else { return "files not written" }
            guard store.countInMonth(upTo: today) == 1 else { return "countInMonth" }

            // 2) 저장소를 새로 열어 읽는다 (앱을 다시 켠 것과 같은 상황)
            let reopened = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard reopened.cuts.count == 1, let loaded = reopened.cut(on: today) else { return "reopen count \(reopened.cuts.count)" }
            guard loaded.id == first.id, loaded.category == .running, loaded.stamp == StampSelection.default, loaded.media == first.media else {
                return "reopened cut differs"
            }

            // 3) 같은 날 다시 저장하면 바뀌고 이전 파일은 지워진다
            let second = try await reopened.save(CutDraft(
                day: today, source: .photo(solidImage(width: 800, height: 600, color: .systemOrange)),
                category: nil, stamp: nil
            ))
            guard reopened.cuts.count == 1, reopened.cut(on: today)?.id == second.id else { return "replace count" }
            // (JSON 날짜는 초 단위라 다시 읽은 값과 비교한다)
            guard second.createdAt == loaded.createdAt else { return "replace should keep createdAt" }
            guard !exists(root, first.media.filePath), !exists(root, first.media.thumbnailPath) else { return "old files kept" }

            // 4) 아직 오지 않은 날은 저장하지 않는다
            let tomorrow = CutDay(date: Calendar.daycut.date(byAdding: .day, value: 1, to: Date()) ?? Date())
            do {
                _ = try await reopened.save(CutDraft(
                    day: tomorrow, source: .photo(solidImage(width: 10, height: 10, color: .gray)), category: nil, stamp: nil
                ))
                return "future day saved"
            } catch CutStore.StoreError.futureDay {
                // 기대한 결과
            }

            // 5) 삭제 후 다시 열어도 비어 있다
            try reopened.delete(second)
            guard reopened.cuts.isEmpty, !exists(root, second.media.filePath) else { return "delete" }
            guard CutStore(repository: try JSONCutRepository(rootURL: root)).cuts.isEmpty else { return "delete not persisted" }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 영상 자르기 (회전 메타데이터 포함)

    private static func videoTrimRoundTrip() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        let source = root.appendingPathComponent("source.mov")
        do {
            // 가로 640×360 으로 찍히고 90도 회전 정보가 붙은 4초 영상 = 화면에서는 세로 360×640
            try await writeTestVideo(to: source, seconds: 4, width: 640, height: 360, rotated: true)
            let sourceInfo = try await MediaImporter.videoInfo(of: AVURLAsset(url: source))
            guard sourceInfo.displaySize == CGSize(width: 360, height: 640) else {
                return "source display size \(sourceInfo.displaySize)"
            }

            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            let cut = try await store.save(CutDraft(
                day: CutDay.today(), source: .video(url: source, start: 1, length: 2), category: .gym, stamp: nil
            ))
            guard cut.media.kind == .video else { return "kind" }
            guard abs(cut.media.duration - 2) < 0.2 else { return "trimmed duration \(cut.media.duration)" }
            guard cut.media.pixelWidth == 360, cut.media.pixelHeight == 640 else {
                return "rotation lost: \(cut.media.pixelWidth)x\(cut.media.pixelHeight)"
            }
            guard !cut.media.hasAudio else { return "unexpected audio" }
            guard exists(root, cut.media.filePath) else { return "clip not written" }
            guard let thumbURL = store.fileURL(cut.media.thumbnailPath),
                  let thumb = UIImage(contentsOfFile: thumbURL.path),
                  thumb.size.height > thumb.size.width
            else { return "thumbnail missing or not portrait" }

            // 3초 구간을 영상 끝 너머에서 고르면 끝에 맞춰 당긴다
            let clamped = try await store.save(CutDraft(
                day: CutDay.today(), source: .video(url: source, start: 3.5, length: 3), category: nil, stamp: nil
            ))
            guard abs(clamped.media.duration - 3) < 0.2 else { return "clamped duration \(clamped.media.duration)" }
            print(String(format: "[selftest] video clips %.2fs, %.2fs", cut.media.duration, clamped.media.duration))
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 깨진 기록 파일 보호

    private static func corruptIndexIsProtected() async -> String? {
        let root = makeTempRoot()
        defer { try? FileManager.default.removeItem(at: root) }
        do {
            let index = root.appendingPathComponent("index.json")
            let garbage = Data("{ not json".utf8)
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            try garbage.write(to: index)
            let store = CutStore(repository: try JSONCutRepository(rootURL: root))
            guard store.storageProblem != nil, !store.canSave else { return "corrupt index not reported" }
            do {
                _ = try await store.save(CutDraft(
                    day: CutDay.today(), source: .photo(solidImage(width: 10, height: 10, color: .gray)), category: nil, stamp: nil
                ))
                return "saved over corrupt index"
            } catch CutStore.StoreError.storageUnavailable {
                // 기대한 결과
            }
            guard (try? Data(contentsOf: index)) == garbage else { return "corrupt index was overwritten" }
            return nil
        } catch {
            return "error \(error)"
        }
    }

    // MARK: - 도우미

    static func makeTempRoot() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("selftest-\(UUID().uuidString)", isDirectory: true)
    }

    static func exists(_ root: URL, _ path: String) -> Bool {
        FileManager.default.fileExists(atPath: root.appendingPathComponent(path).path)
    }

    static func solidImage(width: CGFloat, height: CGFloat, color: UIColor) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }

    struct VideoWriteError: Error, CustomStringConvertible {
        let description: String
    }

    /// 프레임마다 밝기가 조금씩 바뀌는 단색 영상을 만든다.
    static func writeTestVideo(to url: URL, seconds: Int, width: Int, height: Int, rotated: Bool) async throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let writer = try AVAssetWriter(outputURL: url, fileType: .mov)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
        ])
        input.expectsMediaDataInRealTime = false
        if rotated {
            input.transform = CGAffineTransform(rotationAngle: .pi / 2)
        }
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
        ])
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? VideoWriteError(description: "startWriting") }
        writer.startSession(atSourceTime: .zero)

        let fps: Int32 = 30
        for frame in 0..<(seconds * Int(fps)) {
            while !input.isReadyForMoreMediaData {
                try await Task.sleep(nanoseconds: 5_000_000)
            }
            guard let pool = adaptor.pixelBufferPool else { throw VideoWriteError(description: "no pixel buffer pool") }
            var buffer: CVPixelBuffer?
            CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
            guard let buffer else { throw VideoWriteError(description: "no pixel buffer") }
            CVPixelBufferLockBaseAddress(buffer, [])
            if let base = CVPixelBufferGetBaseAddress(buffer) {
                memset(base, Int32(40 + frame % 160), CVPixelBufferGetBytesPerRow(buffer) * height)
            }
            CVPixelBufferUnlockBaseAddress(buffer, [])
            guard adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(frame), timescale: fps)) else {
                throw writer.error ?? VideoWriteError(description: "append frame \(frame)")
            }
        }
        input.markAsFinished()
        await writer.finishWriting()
        guard writer.status == .completed else {
            throw writer.error ?? VideoWriteError(description: "finishWriting status \(writer.status.rawValue)")
        }
    }
}
#endif
