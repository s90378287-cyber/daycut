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
        // 기존 점검은 한국어 문구로 비교한다 (영어는 localizationChecks 가 잠깐 바꿔 본다)
        L10n.overrideLanguage = "ko"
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
            ("multiStampModel", multiStampModelChecks),
            ("trim", trimMathChecks),
            ("stampRender", stampRenderChecks),
            ("stickerRender", stickerRenderChecks),
            ("multiStampRender", multiStampRenderChecks),
            ("watermark", watermarkChecks),
            ("stampColors", stampColorChecks),
            ("stampCustomText", stampCustomTextChecks),
            ("stampPins", stampPinChecks),
            ("doodleStickers", doodleStickerChecks),
            ("theme", themeChecks),
            ("recapPeriod", recapPeriodChecks),
            ("localization", localizationChecks),
            ("frameStamps", frameStampChecks),
            ("metricsStamps", metricsStampChecks),
            ("memoStamps", memoStampChecks),
            ("habits", habitChecks),
            ("widget", widgetChecks),
            ("health", healthChecks),
            ("framing", framingMathChecks),
        ]
        for (name, check) in syncChecks {
            record(name, check())
        }

        let asyncChecks: [(String, () async -> String?)] = [
            ("photo", photoRoundTrip),
            ("video", videoTrimRoundTrip),
            ("corrupt", corruptIndexIsProtected),
            ("stampUpdate", stampUpdateRoundTrip),
            ("cutCategory", cutCategoryUpdateRoundTrip),
            ("framedPhoto", framedPhotoRoundTrip),
            ("framedVideo", framedVideoRoundTrip),
            ("cutExtras", cutExtrasRoundTrip),
            ("photoCard", photoCardExport),
            ("emptyStampCard", emptyStampCardExport),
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
        guard StampPreset.korean.count == 10, StampPreset.english.count == 10 else { return "preset counts" }
        // 편집기 탭 5개 한 줄: 날짜 · 문구(ENGLISH + 한글) · 운동 기록 · 메모 · 스티커 (종목 스티커는 탭에 없음, 프레임은 맨 위 프레임 줄)
        guard StampEditorTab.allCases.map(\.title) == ["날짜", "문구", "운동 기록", "메모", "스티커"] else { return "tab titles" }
        guard StampEditorTab.allCases.map(\.rawValue) == ["dateSport", "phrase", "metrics", "memo", "sticker"] else { return "tab ids" }
        // 문구 탭 = ENGLISH 목록 다음 한글 목록 (영문 → 한글), 직접 쓰기는 두 묶음 그대로
        let phrase = StampEditorTab.phrase.presets(selectedID: nil, category: nil).map(\.id)
        let englishListed = StampPreset.listed(in: .english, selectedID: nil, category: nil).map(\.id)
        let koreanListed = StampPreset.listed(in: .korean, selectedID: nil, category: nil).map(\.id)
        guard phrase == englishListed + koreanListed, phrase.first == "en.done", phrase.contains("ko.ounwan"),
              StampPreset.preset(id: "en.stillMoving")?.allowsCustomText == true, StampPreset.preset(id: "ko.todayCut")?.allowsCustomText == true
        else { return "phrase tab \(phrase)" }
        // 묶음 → 탭: 종목 스티커는 날짜 탭으로 열고(빈 화면 없이), 프레임은 탭 없음. 탭에 없는 묶음은 종목 · 프레임뿐
        guard StampEditorTab(group: .sport) == .dateSport, StampEditorTab(group: .frame) == nil,
              StampEditorTab(group: .english) == .phrase, StampEditorTab(group: .korean) == .phrase,
              Set(StampEditorTab.allCases.flatMap(\.groups)) == Set(StampPreset.Group.allCases).subtracting([.sport, .frame])
        else { return "tab for group" }
        // 종목 스티커는 탭에서만 빠지고 프리셋 · 읽기 · 그리기는 그대로 (이미 붙인 컷)
        guard let gym = StampPreset.preset(id: "sp.gym"), gym.group == .sport, !gym.allowsCustomText,
              StampRenderer.block(for: StampSelection(presetID: "sp.gym", tone: .white, position: .topLeading),
                                  context: StampContext(day: CutDay(year: 2026, month: 12, day: 3), countInMonth: 1, category: .gym), scale: 1) != nil
        else { return "sport sticker should still render" }
        for group in StampPreset.Group.allCases where StampPreset.listed(in: group, selectedID: nil, category: nil).isEmpty {
            return "empty tab \(group.rawValue)"
        }
        // 종목 12개 이상 (기타 제외) · 종목마다 스티커
        let sports = WorkoutCategory.allCases.filter { $0 != .other }
        guard sports.count >= 12 else { return "only \(sports.count) sports" }
        for category in WorkoutCategory.allCases where StampPreset.preset(id: SportDoodle.representative(of: category).presetID) == nil {
            return "missing sport sticker \(category.rawValue)"
        }
        // 새 종목 9개 (rawValue 는 저장 파일에 들어가므로 고정) · 기존 종목 rawValue 그대로
        let added = ["ballet", "golf", "pickleball", "walking", "homeWorkout", "climbing", "basketball", "crossfit", "hyrox"]
        guard added.allSatisfy({ WorkoutCategory(rawValue: $0) != nil }), WorkoutCategory.allCases.last == .other,
              WorkoutCategory(rawValue: "tableTennis") == .tableTennis, WorkoutCategory(rawValue: "boxing") == .boxing
        else { return "new sport categories" }
        guard WorkoutCategory.golf.englishTitle == "GOLF", WorkoutCategory.homeWorkout.title == "홈트", WorkoutCategory.hyrox.englishTitle == "HYROX"
        else { return "new sport names" }
        // 골프 · 농구는 이미 있던 두들(골프채 · 깃발, 농구공 · 골대)이 그 종목 아이템이 된다
        guard SportDoodle.representative(of: .golf) == .golf, SportDoodle.golfFlag.category == .golf,
              SportDoodle.representative(of: .basketball) == .basketball, SportDoodle.basketballHoop.category == .basketball,
              StampPreset.listed(in: .sport, selectedID: nil, category: .golf).prefix(2).map(\.id) == ["sp.golf.club", "sp.golf.flag"],
              StampPreset.listed(in: .sport, selectedID: nil, category: .basketball).prefix(2).map(\.id) == ["sp.basketball.ball", "sp.basketball.hoop"]
        else { return "golf / basketball doodles not linked" }
        // 종목 아이콘(SF Symbols)이 이 OS 에 모두 있다
        for category in WorkoutCategory.allCases where UIImage(systemName: category.symbolName) == nil {
            return "missing SF Symbol \(category.symbolName)"
        }
        guard GraphicSticker.allCases.count >= 16 else { return "graphic sticker count" }
        // 기분 스티커 7종 (스티커 탭 "기분" 묶음)
        let moods = ["shock", "thumbsUp", "love", "sad", "laugh", "burning", "proud"]
        guard moods.allSatisfy({ StampPreset.preset(id: "st.\($0)")?.isMood == true }),
              StampPreset.stickers.filter(\.isMood).count == moods.count,
              StampPreset.preset(id: "st.battery")?.isMood == false
        else { return "mood stickers" }
        // 종목 두들: 30종 이상 · id 겹침 없음 · 종목마다 대표 아이템 + 아이템이 여러 개인 종목 다수
        guard SportDoodle.allCases.count >= 30, StampPreset.sports.count == SportDoodle.allCases.count else { return "sport doodle count" }
        guard Set(StampPreset.all.map(\.id)).count == StampPreset.all.count else { return "duplicate preset id" }
        for category in WorkoutCategory.allCases {
            let doodle = SportDoodle.representative(of: category)
            guard doodle.isRepresentative, doodle.category == category,
                  doodle.rawValue == category.rawValue || [.golf, .basketball].contains(category) else {
                return "representative \(category.rawValue)"
            }
        }
        guard StampPreset.preset(id: "sp.tennis.ball") != nil, StampPreset.preset(id: "sp.gym.kettlebell") != nil else { return "doodle ids" }
        // 소품 보강 24종 (헬스 · 피트니스 공통 · 구기 · 개별 종목 · 간식)
        let addedGear = ["gym.hexDumbbell", "gym.protein", "gym.stringBag", "gym.gloves", "pilates.bosu", "cycling.indoor",
                         "basketball.court", "volleyball.ball", "golf.tee", "fit.ribbon", "fit.megaphone", "fit.scoreboard",
                         "fit.tank", "fit.shorts", "fit.watch", "fit.headphones", "fit.scale", "fit.tape", "fit.step",
                         "fit.checklist", "fit.banana", "fit.apple", "climbing.chalk", "climbing.holds"]
        guard SportDoodle.allCases.count >= 74, addedGear.allSatisfy({ StampPreset.preset(id: "sp.\($0)") != nil }) else { return "added gear doodles" }
        guard SportDoodle.golfTee.category == .golf, SportDoodle.climbingHolds.category == .climbing, SportDoodle.volleyball.category == .other,
              SportDoodle.fitApple.title == "사과"
        else { return "added gear categories" }
        let multi = Dictionary(grouping: SportDoodle.allCases, by: \.category).values.filter { $0.count >= 2 }.count
        guard multi >= 10 else { return "only \(multi) sports with several items" }
        let tennisTab = StampPreset.listed(in: .sport, selectedID: nil, category: .tennis).prefix(4).map(\.id)
        guard tennisTab == ["sp.tennis", "sp.tennis.racket", "sp.tennis.ball", "sp.tennis.court"] else { return "tennis items first" }
        guard StampPreset.listed(in: .sport, selectedID: nil, category: .other).first?.id == "sp.other" else { return "other first" }
        // 종목 스티커는 화이트 선으로 시작 (종목끼리 바꿀 때 · 다른 스탬프는 지금 색 유지)
        if let gym = StampPreset.preset(id: "sp.gym"), let tennis = StampPreset.preset(id: "sp.tennis.ball"),
           let done = StampPreset.preset(id: "en.done") {
            let blackText = StampSelection(presetID: "en.done", tone: .black, position: .topTrailing)
            let fromText = StampSelection.selecting(gym, from: blackText)
            guard fromText.tone == .white, fromText.position == .topTrailing else { return "sport sticker should start white" }
            guard StampSelection.selecting(gym, from: nil).tone == .white else { return "sport sticker from none" }
            let blackSport = StampSelection(presetID: "sp.gym", tone: .black, position: .bottomLeading)
            guard StampSelection.selecting(tennis, from: blackSport).tone == .black else { return "sport to sport keeps tone" }
            guard StampSelection.selecting(done, from: blackSport).tone == .black else { return "text keeps tone" }
            guard StampSelection.selecting(done, from: blackText).tone == .black else { return "text to text keeps tone" }
        } else {
            return "tone presets"
        }

        let context = StampContext(day: CutDay(year: 2026, month: 12, day: 17), countInMonth: 12, category: .tennis)
        let expected: [String: String] = [
            "ko.todayCut": "오늘의 컷",
            "ko.ounwan": "오운완",
            "ko.oneStep": "오늘도 한 걸음",
            "ko.record": "꾸준함의 기록",
            "ko.monthCount": "이번 달 12번째",
            "ko.done": "오늘도 완료",
            "ko.plusOne": "꾸준함 +1",
            "en.done": "done",
            "en.stillMoving": "still moving",
            "en.afterSweat": "after sweat",
            "en.noZeroDay": "no zero day",
            "en.keepGoing": "keep going",
            "en.dayCount": "day 12",
            "en.progress": "12 / 17",
            "en.daycut": "daycut",
            "en.today": "today",
            "en.moveMore": "move more",
            "date.sport": "2026.12.17 THU",
            "date.only": "2026.12.17 THU",
            "date.korean": "12월 17일",
            "date.enShort": "DEC 17",
            "date.enLong": "THU, DEC 17",
        ]
        for (id, text) in expected {
            guard let preset = StampPreset.preset(id: id) else { return "missing preset \(id)" }
            let actual = preset.text(for: context)
            guard actual == text else { return "\(id): '\(actual)' != '\(text)'" }
        }
        guard StampPreset.preset(id: "en.done")?.captionText(for: context) == "// 012" else { return "number caption" }
        guard StampPreset.preset(id: "en.noZeroDay")?.captionText(for: context) == "today's cut" else { return "today's cut caption" }
        // 한글 · 영어 스티커 · 캡션은 끝에 마침표를 붙이지 않는다 (레거시 숨김 문구 포함)
        for preset in StampPreset.all where !preset.isSticker {
            guard !preset.text(for: context).hasSuffix("."), !preset.captionText(for: context).hasSuffix(".") else {
                return "trailing period \(preset.id)"
            }
        }
        let first = StampContext(day: CutDay(year: 2026, month: 12, day: 3), countInMonth: 1, category: nil)
        guard StampPreset.preset(id: "en.progress")?.text(for: first) == "01 / 03" else { return "progress zero padding" }
        guard StampPreset.preset(id: "date.sport")?.showsSportIcon == true else { return "date.sport icon" }
        guard StampPreset.preset(id: "date.only")?.showsSportIcon == false else { return "date.only must not show icon" }
        // 날짜는 기록하는 그날 (다른 날이면 글자도 바뀐다)
        let otherDay = StampContext(day: CutDay(year: 2027, month: 1, day: 4), countInMonth: 1, category: .running)
        let otherExpected: [String: String] = [
            "date.only": "2027.01.04 MON",
            "date.korean": "1월 4일",
            "date.enShort": "JAN 4",
            "date.enLong": "MON, JAN 4",
        ]
        for (id, text) in otherExpected where StampPreset.preset(id: id)?.text(for: otherDay) != text {
            return "\(id) follows record day: expected \(text)"
        }
        // 종목 탭은 이 기록의 종목을 맨 앞에
        guard StampPreset.listed(in: .sport, selectedID: nil, category: .boxing).first?.id == "sp.boxing" else { return "own sport first" }
        // 목록에서 뺀 문구도 지금 고른 것이면 보인다
        guard StampPreset.listed(in: .english, selectedID: "en.moveMore", category: nil).contains(where: { $0.id == "en.moveMore" }),
              !StampPreset.listed(in: .english, selectedID: nil, category: nil).contains(where: { $0.id == "en.moveMore" })
        else { return "unlisted preset visibility" }
        // 스티커는 모두 그림이 있고, 글자 스탬프는 그림이 없다
        for preset in StampPreset.all {
            let artwork = StickerArtwork.artwork(for: preset, context: context, tone: .white)
            guard (artwork != nil) == preset.isSticker else { return "artwork mismatch \(preset.id)" }
        }
        return nil
    }

    // MARK: - 멀티 스탬프 (저장 형식)

    private static func multiStampModelChecks() -> String? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let media = #"{"kind":"photo","filePath":"2026-12/a.jpg","thumbnailPath":"2026-12/a-thumb.jpg","duration":0,"hasAudio":false,"pixelWidth":10,"pixelHeight":10}"#
        func cutJSON(_ stampPart: String) -> Data {
            Data(#"{"id":"0F1E2D3C-4B5A-6978-8796-A5B4C3D2E1F0","day":"2026-12-17","media":\#(media),"category":"tennis",\#(stampPart)"createdAt":"2026-12-17T01:00:00Z","updatedAt":"2026-12-17T01:00:00Z"}"#.utf8)
        }
        do {
            // 1) 예전 파일: 단일 stamp → 1개짜리 배열, 모서리 위치 그대로 (자유 위치 · 크기 · 회전은 기본값)
            let legacy = try decoder.decode(WorkoutCut.self, from: cutJSON(#""stamp":{"presetID":"en.noZeroDay","tone":"black","position":"topTrailing"},"#))
            guard legacy.stamps.count == 1, let one = legacy.stamps.first else { return "legacy stamp not wrapped: \(legacy.stamps.count)" }
            guard one.presetID == "en.noZeroDay", one.tone == .black, one.position == .topTrailing,
                  one.x == nil, one.y == nil, one.scale == 1, one.rotation == 0 else { return "legacy stamp fields" }
            // 2) 스탬프 없던 예전 파일 → 빈 배열
            let none = try decoder.decode(WorkoutCut.self, from: cutJSON(""))
            guard none.stamps.isEmpty else { return "legacy no-stamp should be empty" }
            // 3) 새 형식: stamps 배열 (순서 · 위치 · 크기 · 회전) 그대로 왕복, 예전 키(stamp)는 쓰지 않는다
            var cut = legacy
            cut.stamps = [
                StampSelection(presetID: "date.enLong", tone: .white, position: .bottomLeading, x: 0.25, y: 0.3, scale: 1.8, rotation: -0.4),
                StampSelection(presetID: "sp.tennis.racket", tone: .white, position: .bottomLeading, x: 0.7, y: 0.62, scale: 0.6, rotation: 1.2),
                one,
            ]
            let data = try encoder.encode(cut)
            guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { return "encode object" }
            guard object["stamp"] == nil, (object["stamps"] as? [Any])?.count == 3 else { return "encoded keys" }
            let back = try decoder.decode(WorkoutCut.self, from: data)
            guard back.stamps == cut.stamps else { return "multi stamp round trip" }
            // 4) 이상한 크기 값은 범위 안으로
            let wild = try decoder.decode(StampSelection.self, from: Data(#"{"presetID":"en.done","tone":"white","position":"bottomLeading","scale":99}"#.utf8))
            guard wild.scale == StampSelection.scaleRange.upperBound else { return "scale clamp" }
        } catch {
            return "decode error \(error)"
        }
        // 5) 모서리 스탬프 → 자유 위치 비율: 오른쪽 위 스탬프 중심은 오른쪽 위 사분면
        let context = StampContext(day: CutDay(year: 2026, month: 12, day: 17), countInMonth: 3, category: .tennis)
        guard let center = StampRenderer.normalizedCenter(
            of: StampSelection(presetID: "en.noZeroDay", tone: .white, position: .topTrailing), context: context
        ), center.x > 0.5, center.x < 1, center.y > 0, center.y < 0.5 else { return "legacy corner center" }
        // 6) 새로 붙인 스탬프는 새 id (같은 종류를 여러 번 붙여도 따로 움직인다)
        if let done = StampPreset.preset(id: "en.done") {
            let a = StampSelection.selecting(done, from: nil)
            let b = StampSelection.selecting(done, from: a)
            guard a.id != b.id else { return "selecting should make a new id" }
        }
        // 7) 편집 캔버스 값 정리
        guard StampEditCanvas.clampUnit(1.4) == 1, StampEditCanvas.clampUnit(-0.2) == 0 else { return "clamp unit" }
        guard StampEditCanvas.clampScale(10) == StampSelection.scaleRange.upperBound else { return "clamp scale" }
        guard StampEditCanvas.tidyRotation(0.03) == 0, abs(StampEditCanvas.tidyRotation(2 * .pi + 1) - 1) < 1e-9 else { return "tidy rotation" }
        return nil
    }

    // MARK: - 앱 테마

    /// 한국어 · 영어 문자열 카탈로그(리소스 번들의 ko/en.lproj)와 날짜 표기, 그림에 들어가는 글자는 언어와 상관없는지
    private static func localizationChecks() -> String? {
        defer { L10n.overrideLanguage = "ko" }
        guard L10n.resourceBundle.path(forResource: "en", ofType: "lproj") != nil else {
            return "no en.lproj in \(L10n.resourceBundle.bundlePath)"
        }
        let day = CutDay(year: 2026, month: 12, day: 17)
        let month = CutMonth(year: 2026, month: 12)
        let context = StampContext(day: day, countInMonth: 3, category: .homeWorkout)
        let stampTexts = { ["ko.ounwan", "ko.monthCount", "date.korean", "en.done"].map { StampPreset.preset(id: $0)?.text(for: context) ?? "-" } }

        L10n.overrideLanguage = "ko"
        let koStamps = stampTexts()
        let ko: [(String, String)] = [
            (L10n.s("닫기"), "닫기"),
            (L10n.f("%lld컷을 9:16 영상으로 잇는 중…", 3), "3컷을 9:16 영상으로 잇는 중…"),
            (WorkoutCategory.homeWorkout.title, "홈트"),
            (L10n.monthName(12), "12월"),
            (L10n.monthDay(day), "12월 17일"),
            (L10n.monthYear(month), "2026년 12월"),
        ]
        for (got, want) in ko where got != want { return "ko \(want) -> \(got)" }

        L10n.overrideLanguage = "en"
        let en: [(String, String)] = [
            (L10n.s("닫기"), "Close"),
            (L10n.s("사진 1장 또는\n짧은 영상 1개"), "1 photo or\n1 short video"),
            (L10n.f("%lld컷을 9:16 영상으로 잇는 중…", 1), "Joining 1 cut into a 9:16 video…"),
            (L10n.f("%lld컷을 9:16 영상으로 잇는 중…", 3), "Joining 3 cuts into a 9:16 video…"),
            (L10n.f("%.1f초", 2.5), "2.5s"),
            (WorkoutCategory.homeWorkout.title, "Home workout"),
            (StampPreset.Group.korean.title, "Korean"),
            (StampFrame.sportsData.title, "Sports Data"),
            (StampFrame.retroFilm.detail, "Camcorder · Film"),
            (StampPreset.Group.frame.title, "Frames"),
            (L10n.monthName(12), "December"),
            (L10n.monthDay(day), "December 17"),
            (L10n.monthYear(month), "December 2026"),
        ]
        for (got, want) in en where got != want { return "en \(want) -> \(got)" }
        // 스탬프 · 카드에 그려지는 글자는 언어가 바뀌어도 그대로 (한글 스탬프 · 한글 날짜 · ENGLISH)
        let enStamps = stampTexts()
        guard koStamps == enStamps, koStamps == ["오운완", "이번 달 3번째", "12월 17일", "done"] else {
            return "stamp text depends on language: \(koStamps) vs \(enStamps)"
        }
        return nil
    }

    private static func themeChecks() -> String? {
        guard ThemeRGB(hex: "#FF7A8C")?.hex == "#FF7A8C", ThemeRGB(hex: "dcff3d")?.hex == "#DCFF3D" else { return "hex round trip" }
        guard ThemeRGB(hex: "#12") == nil else { return "bad hex accepted" }
        guard AppTheme.Accent.presets.count >= 5 else { return "accent preset count" }

        // 버튼 글자색(검정/흰색)은 포인트 색 위에서 늘 읽혀야 한다
        let samples = AppTheme.Accent.presets.compactMap(\.presetRGB) + [
            ThemeRGB(red: 1, green: 0, blue: 0), ThemeRGB(red: 0.1, green: 0.1, blue: 0.5),
            ThemeRGB(red: 0.5, green: 0.5, blue: 0.5), ThemeRGB(red: 1, green: 1, blue: 0.2), ThemeRGB(red: 0.02, green: 0.02, blue: 0.02),
        ]
        for rgb in samples {
            for mode in AppTheme.Mode.allCases {
                var theme = AppTheme()
                theme.mode = mode
                theme.accent = .custom
                theme.customRGB = rgb
                let onAccent = theme.onAccentRGB.contrast(with: theme.accentRGB)
                guard onAccent >= 4.4 else { return "onAccent contrast \(String(format: "%.2f", onAccent)) for \(rgb.hex)" }
                // 배경 위 강조 글자(오늘 날짜 등)도 3:1 이상
                let ink = theme.accentInkRGB.contrast(with: theme.palette.background)
                guard ink >= 3 else { return "accentInk contrast \(String(format: "%.2f", ink)) for \(rgb.hex) \(mode.rawValue)" }
            }
        }
        var navy = AppTheme()
        navy.accent = .custom
        navy.customRGB = ThemeRGB(red: 0.1, green: 0.1, blue: 0.5)
        guard navy.onAccentRGB == .white else { return "dark accent should get white text" }
        guard AppTheme().onAccentRGB != .white else { return "lime accent should get dark text" }

        // 저장 → 다시 열기 → 되돌리기 (점검 전용 UserDefaults)
        let suite = "daycut.selftest.theme"
        guard let defaults = UserDefaults(suiteName: suite) else { return "defaults suite" }
        defaults.removePersistentDomain(forName: suite)
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ThemeStore(defaults: defaults)
        guard store.theme.mode == .dark, store.theme.accent == .lime else { return "default theme is not dark + lime" }
        store.setMode(.light)
        store.setAccent(.coral)
        var reopened = ThemeStore(defaults: defaults)
        guard reopened.theme.mode == .light, reopened.theme.accent == .coral else { return "theme not persisted" }
        let custom = ThemeRGB(red: 0.2, green: 0.4, blue: 0.8)
        reopened.setCustomColor(custom)
        reopened = ThemeStore(defaults: defaults)
        guard reopened.theme.accent == .custom, reopened.theme.accentRGB.hex == custom.hex else { return "custom color not persisted" }
        reopened.reset()
        guard ThemeStore(defaults: defaults).theme == AppTheme.default else { return "reset not persisted" }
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
                category: .running, stamps: [StampSelection.default]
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
            guard loaded.id == first.id, loaded.category == .running, loaded.stamps == [StampSelection.default], loaded.media == first.media else {
                return "reopened cut differs"
            }

            // 3) 같은 날 다시 저장하면 바뀌고 이전 파일은 지워진다
            let second = try await reopened.save(CutDraft(
                day: today, source: .photo(solidImage(width: 800, height: 600, color: .systemOrange)),
                category: nil, stamps: []
            ))
            guard reopened.cuts.count == 1, reopened.cut(on: today)?.id == second.id else { return "replace count" }
            // (JSON 날짜는 초 단위라 다시 읽은 값과 비교한다)
            guard second.createdAt == loaded.createdAt else { return "replace should keep createdAt" }
            guard !exists(root, first.media.filePath), !exists(root, first.media.thumbnailPath) else { return "old files kept" }

            // 4) 아직 오지 않은 날은 저장하지 않는다
            let tomorrow = CutDay(date: Calendar.daycut.date(byAdding: .day, value: 1, to: Date()) ?? Date())
            do {
                _ = try await reopened.save(CutDraft(
                    day: tomorrow, source: .photo(solidImage(width: 10, height: 10, color: .gray)), category: nil, stamps: []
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
                day: CutDay.today(), source: .video(url: source, start: 1, length: 2), category: .gym, stamps: []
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
                day: CutDay.today(), source: .video(url: source, start: 3.5, length: 3), category: nil, stamps: []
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
                    day: CutDay.today(), source: .photo(solidImage(width: 10, height: 10, color: .gray)), category: nil, stamps: []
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
