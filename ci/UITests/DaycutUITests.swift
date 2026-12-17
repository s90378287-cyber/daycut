import XCTest

/// 사람이 쓰듯 앱을 조작하는 자동 테스트 (GitHub Actions 의 iPhone 시뮬레이터에서 실행).
///
/// - testA: 빈 홈 (이번 달 제목 · 0 CUTS · 빈 안내 · 컷이 없으면 결산 배너 비활성) + 달 이동
/// - testB: 기록 추가 화면 열기 · 종목 선택 · 닫기 (아직 고른 사진이 없으면 [다음] 비활성)
/// - testC: 사진첩에서 고르기 → [다음] → 스탬프 편집(종류 · 색 · 위치) → 저장 → 캘린더 오늘 칸에 기록
///          → 앱 재시작 후 유지 → 월간 결산 영상 만들기 → 상세(스탬프 바꾸기) → 삭제
///   (CI 가 시뮬레이터 사진첩에 캡처 이미지를 넣어 둔다. 테스트가 만든 기록은 마지막에 지운다)
///   스탬프 편집에서는 그래픽 스티커(방전 1%) · 종목 스티커(헬스, 고른 종목이 맨 앞) · 날짜 탭도 눌러 본다.
/// - testD: 앱 테마 — 라이트 + 코랄 핑크로 바꾸면 홈 주요 버튼 색이 바로 바뀌고, 앱을 다시 켜도 유지 → 기본으로 되돌리기
///
/// 단계별 화면은 UITEST_SCREENSHOT_DIR 폴더(PNG)와 테스트 결과 첨부로 남긴다.
final class DaycutUITests: XCTestCase {
    private var app: XCUIApplication!
    private var shotIndex = 0

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: - 홈

    func testAEmptyHomeAndMonthNavigation() throws {
        app.launch()
        let title = element("home.monthTitle")
        XCTAssertTrue(title.waitForExistence(timeout: 30), "홈의 연/월 제목이 없어요")
        XCTAssertTrue(waitForLabelContaining(title, Self.monthTitle(offset: 0), timeout: 15), "이번 달이 아니에요: \(title.label)")

        let count = element("home.cutCount")
        XCTAssertTrue(count.exists, "컷 수 배지가 없어요")
        XCTAssertTrue(count.label.hasSuffix("CUTS") || count.label.hasSuffix("CUT"), "배지 글자가 이상해요: \(count.label)")

        let add = element("home.addCutButton")
        XCTAssertTrue(add.exists && add.isEnabled, "오늘의 컷 남기기 버튼이 없거나 꺼져 있어요")

        let recap = element("home.recapPreview")
        XCTAssertTrue(recap.exists, "이번 달 영상 미리보기 배너가 없어요")
        if cutCount() == 0 {
            XCTAssertFalse(recap.isEnabled, "컷이 없는데 결산 배너가 눌려요")
        }

        XCTAssertFalse(element("home.nextMonth").isEnabled, "이번 달에서 다음 달로 갈 수 있어요")
        XCTAssertTrue(element("calendar.day.\(Self.todayKey())").exists, "캘린더에 오늘 칸이 없어요")
        shot("home")

        element("home.previousMonth").tap()
        XCTAssertTrue(waitForLabelContaining(title, Self.monthTitle(offset: -1), timeout: 15), "이전 달로 가지 않았어요: \(title.label)")
        XCTAssertTrue(element("home.nextMonth").isEnabled, "지난달에서 다음 달 버튼이 꺼져 있어요")
        shot("home-previous-month")

        element("home.nextMonth").tap()
        XCTAssertTrue(waitForLabelContaining(title, Self.monthTitle(offset: 0), timeout: 15), "이번 달로 돌아오지 않았어요: \(title.label)")
    }

    // MARK: - 기록 추가 화면

    func testBAddCutScreenOpensAndCloses() throws {
        app.launch()
        let add = element("home.addCutButton")
        XCTAssertTrue(add.waitForExistence(timeout: 30), "오늘의 컷 남기기 버튼이 없어요")
        add.tap()

        let library = element("addCut.pickFromLibrary")
        XCTAssertTrue(library.waitForExistence(timeout: 15), "기록 추가 화면이 열리지 않았어요")
        XCTAssertTrue(element("addCut.canvas").exists, "9:16 미리보기 칸이 없어요")
        XCTAssertFalse(element("addCut.next").isEnabled, "사진·영상 없이 다음으로 갈 수 있어요")
        XCTAssertTrue(element("addCut.camera").exists, "카메라 버튼이 없어요")

        let running = element("addCut.category.running")
        XCTAssertTrue(running.exists, "러닝 종목 칩이 없어요")
        running.tap()
        XCTAssertTrue(waitFor { running.isSelected }, "러닝을 눌러도 선택되지 않았어요")
        shot("add-cut-empty")

        running.tap()
        XCTAssertTrue(waitFor { !running.isSelected }, "러닝을 다시 눌러도 선택이 풀리지 않았어요")

        element("addCut.close").tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "닫아도 홈으로 돌아오지 않았어요")
    }

    // MARK: - 사진 기록 저장 · 유지 · 삭제

    func testCPickPhotoSaveRelaunchAndDelete() throws {
        app.launch()
        let todayCell = element("calendar.day.\(Self.todayKey())")
        XCTAssertTrue(todayCell.waitForExistence(timeout: 30), "캘린더에 오늘 칸이 없어요")
        if todayCell.label.contains("기록 있음") {
            // 이전 실행이 남긴 기록이 있으면 먼저 지운다 (테스트 기록만 있는 시뮬레이터)
            deleteCut(in: todayCell)
        }
        let startCount = cutCount()

        element("home.addCutButton").tap()
        let library = element("addCut.pickFromLibrary")
        XCTAssertTrue(library.waitForExistence(timeout: 15), "기록 추가 화면이 열리지 않았어요")
        element("addCut.category.gym").tap()
        library.tap()

        // 시스템 사진 고르기 화면에서 첫 사진(또는 영상)을 누른다.
        // 사진 고르기는 다른 프로세스에서 그려져 사진 칸이 접근성 요소로 안 보일 수 있다 → 그때는 화면 위치로 누른다.
        var asset: XCUIElement?
        _ = waitFor(timeout: 30) {
            asset = firstPickerAsset()
            return asset != nil
        }
        shot("photo-picker")
        if let asset {
            asset.tap()
        } else {
            print("[uitest] picker cells not exposed; tapping the first grid column by position")
            // 첫 줄 · 둘째 줄 첫 칸 어디든 사진이다 (안내 배너가 있으면 첫 줄, 없으면 둘째 줄)
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.165, dy: 0.43)).tap()
        }

        let next = element("addCut.next")
        XCTAssertTrue(waitFor(timeout: 60) { next.exists && next.isEnabled }, "사진을 골라도 [다음] 버튼이 켜지지 않았어요")
        shot("add-cut-picked")
        next.tap()

        // 스탬프 편집: 영어 NO ZERO DAY · 블랙 · 오른쪽 위
        XCTAssertTrue(element("stamp.canvas").waitForExistence(timeout: 15), "스탬프 편집 화면이 열리지 않았어요")
        let noZero = element("stamp.preset.en.noZeroDay")
        XCTAssertTrue(noZero.waitForExistence(timeout: 10), "NO ZERO DAY 스탬프가 없어요")
        noZero.tap()
        XCTAssertTrue(waitFor { noZero.isSelected }, "NO ZERO DAY 가 선택되지 않았어요")
        element("stamp.tone.black").tap()
        element("stamp.position.topTrailing").tap()
        XCTAssertTrue(waitFor { self.element("stamp.position.topTrailing").isSelected }, "오른쪽 위가 선택되지 않았어요")
        element("stamp.group.korean").tap()
        XCTAssertTrue(element("stamp.preset.ko.monthCount").waitForExistence(timeout: 10), "한글 스탬프 목록이 없어요")
        shot("stamp-editor")
        // 날짜만 스탬프: 기록하는 날(오늘)의 날짜가 자동으로 들어간다
        element("stamp.group.dateSport").tap()
        let dateOnly = element("stamp.preset.date.only")
        XCTAssertTrue(dateOnly.waitForExistence(timeout: 10), "날짜만 스탬프가 없어요")
        let dateLine = DateFormatter()
        dateLine.locale = Locale(identifier: "en_US_POSIX")
        dateLine.dateFormat = "yyyy.MM.dd EEE"
        let todayLine = dateLine.string(from: Date()).uppercased()
        XCTAssertTrue(waitForLabelContaining(dateOnly, todayLine, timeout: 15), "날짜만 스탬프에 오늘 날짜가 없어요: \(dateOnly.label)")
        XCTAssertTrue(element("stamp.preset.date.ko").exists && element("stamp.preset.date.enWeekday").exists, "한글 · 영문 날짜 스티커가 없어요")
        shot("stamp-date")

        // 그래픽 스티커: 방전 배터리 1%
        element("stamp.group.graphic").tap()
        let battery = element("stamp.preset.gfx.battery")
        XCTAssertTrue(battery.waitForExistence(timeout: 10), "그래픽 스티커 탭에 방전 1% 스티커가 없어요")
        battery.tap()
        XCTAssertTrue(waitFor { battery.isSelected }, "방전 1% 스티커가 선택되지 않았어요")
        shot("stamp-graphic")

        // 종목 스티커: 이 기록에서 고른 헬스가 맨 앞
        element("stamp.group.sport").tap()
        let gymSticker = element("stamp.preset.sport.gym")
        XCTAssertTrue(gymSticker.waitForExistence(timeout: 10), "종목 스티커 탭에 헬스 스티커가 없어요")
        XCTAssertTrue(element("stamp.preset.sport.boxing").exists, "종목 스티커(복싱)가 없어요")
        gymSticker.tap()
        XCTAssertTrue(waitFor { gymSticker.isSelected }, "헬스 스티커가 선택되지 않았어요")
        shot("stamp-sport")

        // 저장은 영어 no zero day 로 (뒤에서 상세 화면이 이 선택을 확인한다)
        element("stamp.group.english").tap()
        XCTAssertTrue(noZero.waitForExistence(timeout: 10), "ENGLISH 탭으로 돌아오지 않았어요")
        noZero.tap()
        XCTAssertTrue(waitFor { noZero.isSelected }, "no zero day 가 다시 선택되지 않았어요")
        XCTAssertTrue(element("stamp.tone.black").isSelected, "블랙 색이 유지되지 않았어요")
        let save = element("stamp.save")
        XCTAssertTrue(save.isEnabled, "스탬프 화면의 저장 버튼이 꺼져 있어요")
        save.tap()

        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 60), "저장 후 홈으로 돌아오지 않았어요")
        XCTAssertTrue(waitForLabelContaining(todayCell, "기록 있음", timeout: 60), "오늘 칸에 기록이 없어요: \(todayCell.label)")
        XCTAssertEqual(cutCount(), startCount + 1, "컷 수가 1 늘지 않았어요")
        shot("home-saved")

        // 앱을 완전히 껐다 켜도 남아 있는지
        app.terminate()
        app.launch()
        let relaunchedCell = element("calendar.day.\(Self.todayKey())")
        XCTAssertTrue(relaunchedCell.waitForExistence(timeout: 30))
        XCTAssertTrue(waitForLabelContaining(relaunchedCell, "기록 있음", timeout: 15), "다시 켜니 기록이 사라졌어요")
        XCTAssertEqual(cutCount(), startCount + 1, "다시 켠 뒤 컷 수가 달라요")
        shot("home-after-relaunch")

        // 월간 결산 영상 만들기 (인트로 + 사진 1컷)
        let recap = element("home.recapPreview")
        XCTAssertTrue(waitFor { recap.isEnabled }, "컷이 있는데 결산 배너가 꺼져 있어요")
        recap.tap()
        let make = element("recap.make")
        XCTAssertTrue(make.waitForExistence(timeout: 15), "월간 결산 화면이 열리지 않았어요")
        XCTAssertTrue(element("recap.audio.original").exists && element("recap.audio.muted").exists, "오디오 선택(현장 소리/무음)이 없어요")
        shot("recap-options")
        make.tap()
        XCTAssertTrue(element("recap.saveToPhotos").waitForExistence(timeout: 300), "월간 영상을 만들지 못했어요")
        XCTAssertTrue(element("recap.share").exists, "SNS 공유 버튼이 없어요")
        XCTAssertFalse(app.alerts.firstMatch.exists, "영상 만들기에서 오류 알림이 떴어요: \(app.alerts.firstMatch.label)")
        shot("recap-made")
        element("recap.close").tap()
        XCTAssertTrue(waitFor { !self.element("recap.close").exists }, "결산 화면이 닫히지 않았어요")

        // 상세 → 스탬프 확인 → 삭제
        relaunchedCell.tap()
        let detailDate = element("detail.date")
        XCTAssertTrue(detailDate.waitForExistence(timeout: 15), "상세 화면이 열리지 않았어요")
        XCTAssertTrue(app.staticTexts["헬스"].exists, "고른 종목(헬스)이 상세에 없어요")
        XCTAssertTrue(element("detail.share").exists, "9:16 저장/공유 버튼이 없어요")
        element("detail.editStamp").tap()
        XCTAssertTrue(element("stamp.preset.en.noZeroDay").waitForExistence(timeout: 15), "스탬프 바꾸기 화면이 열리지 않았어요")
        XCTAssertTrue(waitFor { self.element("stamp.preset.en.noZeroDay").isSelected }, "저장한 스탬프(NO ZERO DAY)가 남아 있지 않아요")
        XCTAssertTrue(element("stamp.tone.black").isSelected, "저장한 색(블랙)이 남아 있지 않아요")
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(detailDate.waitForExistence(timeout: 15), "스탬프 화면에서 상세로 돌아오지 않았어요")
        shot("detail")
        deleteFromDetail()
        XCTAssertTrue(waitForLabelContaining(relaunchedCell, "기록 없음", timeout: 15), "삭제해도 오늘 칸에 기록이 남아 있어요")
        XCTAssertEqual(cutCount(), startCount, "삭제 후 컷 수가 그대로예요")
        shot("home-deleted")
    }

    // MARK: - 앱 테마

    func testDThemeChangeAppliesAndPersists() throws {
        app.launch()
        let add = element("home.addCutButton")
        XCTAssertTrue(add.waitForExistence(timeout: 30), "홈이 열리지 않았어요")
        let before = buttonColor(add)

        openThemeSheet()
        XCTAssertTrue(element("theme.preview").exists, "테마 미리보기가 없어요")
        XCTAssertTrue(element("theme.accent.custom").exists, "직접 고르기(색 고르기)가 없어요")
        for preset in ["neonLime", "coralPink", "skyBlue", "lavender", "warmOrange"] {
            XCTAssertTrue(element("theme.accent.\(preset)").exists, "기본 포인트 색 \(preset) 이 없어요")
        }
        shot("theme-sheet")

        let light = element("theme.mode.light")
        light.tap()
        XCTAssertTrue(waitFor { light.isSelected }, "라이트 바탕이 선택되지 않았어요")
        let coral = element("theme.accent.coralPink")
        coral.tap()
        XCTAssertTrue(waitFor { coral.isSelected }, "코랄 핑크가 선택되지 않았어요")
        shot("theme-sheet-light-coral")

        element("theme.done").tap()
        XCTAssertTrue(waitFor { !self.element("theme.mode.light").exists }, "테마 시트가 닫히지 않았어요")
        XCTAssertTrue(add.waitForExistence(timeout: 15) && add.isEnabled, "홈 주요 버튼이 없어요")
        // 주요 버튼이 코랄(빨강이 강하고 초록이 낮은 색)로 바뀌었는지 화면 픽셀로 확인한다
        XCTAssertTrue(waitFor {
            let c = self.buttonColor(add)
            return c.r > 200 && c.g < 160 && c.b > 80
        }, "주요 버튼 색이 코랄로 바뀌지 않았어요: 전 \(before) / 후 \(buttonColor(add))")
        shot("home-light-coral")

        // 앱을 껐다 켜도 유지
        app.terminate()
        app.launch()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 30), "다시 켠 홈이 열리지 않았어요")
        XCTAssertTrue(waitFor {
            let c = self.buttonColor(self.element("home.addCutButton"))
            return c.r > 200 && c.g < 160
        }, "다시 켜니 테마가 돌아갔어요")
        openThemeSheet()
        XCTAssertTrue(waitFor { self.element("theme.mode.light").isSelected && self.element("theme.accent.coralPink").isSelected },
                      "다시 켠 뒤 테마 선택이 남아 있지 않아요")

        // 기본(다크 + 네온 라임)으로 되돌린다 — 다른 테스트 · 화면 캡처가 기본 테마를 보도록
        element("theme.reset").tap()
        XCTAssertTrue(waitFor { self.element("theme.mode.dark").isSelected && self.element("theme.accent.neonLime").isSelected },
                      "기본 테마로 돌아가지 않았어요")
        element("theme.done").tap()
        XCTAssertTrue(waitFor {
            let c = self.buttonColor(self.element("home.addCutButton"))
            return c.g > 200 && c.b < 140
        }, "되돌린 뒤 주요 버튼이 라임이 아니에요: \(buttonColor(element("home.addCutButton")))")
    }

    private func openThemeSheet() {
        let button = element("home.themeButton")
        XCTAssertTrue(button.waitForExistence(timeout: 30), "홈의 테마 버튼이 없어요")
        button.tap()
        XCTAssertTrue(element("theme.mode.light").waitForExistence(timeout: 15), "테마 시트가 열리지 않았어요")
    }

    /// 버튼 왼쪽 안쪽(글자 없는 자리) 화면 픽셀 색
    private func buttonColor(_ button: XCUIElement) -> (r: Int, g: Int, b: Int) {
        let frame = button.frame
        let screenshot = XCUIScreen.main.screenshot().image
        guard let cg = screenshot.cgImage, screenshot.size.width > 0 else { return (0, 0, 0) }
        let scale = CGFloat(cg.width) / screenshot.size.width
        let x = Int((frame.minX + 14) * scale)
        let y = Int(frame.midY * scale)
        var pixel = [UInt8](repeating: 0, count: 4)
        let drawn = pixel.withUnsafeMutableBytes { raw -> Bool in
            guard let context = CGContext(
                data: raw.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            // (x, y) 픽셀이 1×1 칸에 오도록 옮겨 그린다 (CG 좌표는 아래가 0)
            context.draw(cg, in: CGRect(x: -x, y: y - cg.height + 1, width: cg.width, height: cg.height))
            return true
        }
        return drawn ? (Int(pixel[0]), Int(pixel[1]), Int(pixel[2])) : (0, 0, 0)
    }

    // MARK: - 도우미

    private func deleteCut(in cell: XCUIElement) {
        cell.tap()
        XCTAssertTrue(element("detail.date").waitForExistence(timeout: 15), "상세 화면이 열리지 않았어요")
        deleteFromDetail()
        XCTAssertTrue(waitForLabelContaining(cell, "기록 없음", timeout: 15), "남아 있던 기록을 지우지 못했어요")
    }

    private func deleteFromDetail() {
        element("detail.delete").tap()
        // 확인 창의 "삭제" (상세 화면의 삭제 버튼과 이름이 같아 식별자로 구분한다)
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "삭제", "detail.delete")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 15), "삭제 확인 창이 없어요")
        confirm.tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "삭제 후 홈으로 돌아오지 않았어요")
    }

    /// 시스템 사진 고르기 화면의 사진 칸 (우리 화면의 작은 아이콘 그림은 빼고, 누를 수 있는 큰 그림)
    private func firstPickerAsset() -> XCUIElement? {
        let screen = app.frame
        for query in [app.images, app.cells] {
            if let found = query.allElementsBoundByIndex.first(where: { item in
                item.exists && item.frame.width > 60 && item.frame.height > 60
                    && item.frame.width < screen.width * 0.6 && item.frame.minY > screen.height * 0.25
                    && !item.identifier.hasPrefix("addCut") && item.isHittable
            }) {
                return found
            }
        }
        return nil
    }

    /// "3 CUTS" → 3
    private func cutCount() -> Int {
        let label = element("home.cutCount").label
        return Int(label.split(separator: " ").first ?? "") ?? -1
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    private static func todayKey() -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: Date())
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private static func monthTitle(offset: Int) -> String {
        let date = calendar.date(byAdding: .month, value: offset, to: Date()) ?? Date()
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d.%02d", parts.year ?? 0, parts.month ?? 0)
    }

    /// 느린 러너에서는 화면을 한 번 읽는 데도 몇 초 걸려서, 최소 15초는 기다린다
    private func waitForLabelContaining(_ element: XCUIElement, _ text: String, timeout: TimeInterval) -> Bool {
        waitFor(timeout: timeout) { element.exists && element.label.contains(text) }
    }

    private func waitFor(timeout: TimeInterval = 15, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(max(timeout, 15))
        repeat {
            if condition() { return true }
            usleep(500_000)
        } while Date() < deadline
        return condition()
    }

    private func shot(_ name: String) {
        shotIndex += 1
        let testName = String(name.prefix(40))
        let fileName = String(format: "%@-%02d-%@", Self.testPrefix(for: self.name), shotIndex, testName)
        let png = XCUIScreen.main.screenshot().pngRepresentation

        let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
        attachment.name = fileName
        attachment.lifetime = .keepAlways
        add(attachment)

        guard let dir = ProcessInfo.processInfo.environment["UITEST_SCREENSHOT_DIR"], !dir.isEmpty else { return }
        let folder = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? png.write(to: folder.appendingPathComponent("\(fileName).png"))
    }

    /// "-[DaycutUITests testAEmptyHome…]" → "A"
    private static func testPrefix(for name: String) -> String {
        guard let range = name.range(of: " test") else { return "X" }
        return String(name[range.upperBound...].prefix(1))
    }

    override func tearDownWithError() throws {
        // 실패한 순간의 화면을 남긴다
        if let run = testRun, run.failureCount > 0 {
            shot("zz-fail")
        }
    }
}
