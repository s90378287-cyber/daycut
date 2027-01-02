import XCTest

/// 사람이 쓰듯 앱을 조작하는 자동 테스트 (GitHub Actions 의 iPhone 시뮬레이터에서 실행).
///
/// - testA: 빈 홈 (이번 달 제목 · 0 CUTS · 빈 안내 · 컷이 없으면 결산 배너 비활성) + 달 이동
/// - testB: 기록 추가 화면 열기 · 종목 선택 · 닫기 (아직 고른 사진이 없으면 [다음] 비활성)
/// - testC1 · C2 · C3: 사진첩에서 고르기 → [다음] → 스탬프 편집 (새 컷은 스탬프 없이 시작). 셋 다 앱을 새로 켜서 시작하고, 실패하면 그 테스트만 다시 돈다.
///   - C1: 스탬프(done · no zero day 색 · 위치 · 직접 쓴 문구 · 상단 고정 · 끌기 · 핀치 · 회전 · 날짜) + 한 줄 메모 → 저장 →
///         캘린더 · 연속 기록 → 앱 재시작 후 유지 → 상세(스탬프 · 메모 그대로, 메모 고치기) → 삭제
///   - C2: 스탬프 편집 둘러보기 (날짜 붙이기 · 바꾸기 · 지우기 → 빈 상태, 운동 기록 · 메모 탭, 스와이프 뒤로가기 막힘 · 나가기 확인,
///         한글 · 스티커 · 종목 · 포인트 색 · 날짜 · 붙인 스탬프 칩 · × 삭제 · 프레임) → 저장하지 않고 나가기 → 기록이 생기지 않음
///   - C3: done 하나로 저장 → 월간 결산 옵션 → 영상 만들기 → 완성 → 닫기 → 삭제
///   (CI 가 시뮬레이터 사진첩에 캡처 이미지를 넣어 둔다. 테스트가 만든 기록은 마지막에 지운다)
/// - testD: 홈 팔레트 버튼 → 테마 시트 → 라이트 · 코랄 핑크 → 홈에 반영 → 재시작 후 유지 → 기본 테마로 되돌리기
/// - testE: 시뮬레이터 홈 화면에 DAYCUT 앱 아이콘이 보이는지 (캡처)
/// - testF: 영어 스모크 — 시스템 언어 English 로 켜면 영어 화면 · 영어 날짜(December 25),
///          테마 · 언어 시트에서 한국어로 → 홈이 한국어 → 재시작 후 유지 → 시스템으로 되돌리기
///
/// A~E 는 한국어 문구로 화면을 찾으므로 시스템 언어를 한국어로 고정하고(-AppleLanguages (ko)),
/// 앱 안 언어 설정도 '시스템 따라가기'로 고정한다(-app.language system, 실행 인자가 저장 값보다 앞선다).
///
/// 단계별 화면은 UITEST_SCREENSHOT_DIR 폴더(PNG)와 테스트 결과 첨부로 남긴다.
final class DaycutUITests: XCTestCase {
    private var app: XCUIApplication!
    private var shotIndex = 0

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = Self.koreanArguments
    }

    /// DEBUG 빌드 전용: 월간 결산 영상을 가벼운 경로(432×768 · 15fps · 클립마다 0.5초 · 무음)로 만든다.
    /// 느린 시뮬레이터에서 1080×1920 렌더링을 기다리지 않게 하려고 UI 테스트에서만 넘긴다 (화면 흐름 · 버튼은 같다).
    private static let fastRecapArguments = ["-fastRecapExport", "YES"]
    private static let koreanArguments = ["-AppleLanguages", "(ko)", "-AppleLocale", "ko_KR", "-app.language", "system"] + fastRecapArguments
    /// 영어 시스템. 앱 안 언어 설정은 고정하지 않는다 (테스트가 직접 바꾼다)
    private static let englishArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + fastRecapArguments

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
            XCTAssertFalse(element("home.streak").exists, "기록이 없는데 연속 기록 배지가 보여요")
        }
        XCTAssertTrue(element("home.settings").exists, "홈에 설정(톱니) 버튼이 없어요")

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
        // 새 종목 9개 (기타 앞)
        for id in ["ballet", "golf", "pickleball", "walking", "homeWorkout", "climbing", "basketball", "crossfit", "hyrox"] {
            XCTAssertTrue(element("addCut.category.\(id)").exists, "새 종목 칩(\(id))이 없어요")
        }
        running.tap()
        XCTAssertTrue(waitFor { running.isSelected }, "러닝을 눌러도 선택되지 않았어요")
        shot("add-cut-empty")

        running.tap()
        XCTAssertTrue(waitFor { !running.isSelected }, "러닝을 다시 눌러도 선택이 풀리지 않았어요")

        element("addCut.close").tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "닫아도 홈으로 돌아오지 않았어요")

        // 위젯이 여는 주소 daycut://add → 오늘의 컷 남기기 화면 (위젯 화면 자체는 시뮬레이터에서 검사하지 않는다)
        app.open(URL(string: "daycut://add")!)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let openButton = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["열기", "Open"])).firstMatch
        if openButton.waitForExistence(timeout: 3) { openButton.tap() }
        XCTAssertTrue(element("addCut.pickFromLibrary").waitForExistence(timeout: 20), "daycut://add 로 기록 추가 화면이 열리지 않았어요")
        shot("deeplink-add")
        element("addCut.close").tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "주소로 연 화면을 닫아도 홈으로 돌아오지 않았어요")
    }

    // MARK: - C1 사진 기록 저장 · 재시작 유지 · 상세 · 삭제

    /// 사진 고르기 → 새 컷은 빈 상태(기본 날짜 스탬프 없음) → done · no zero day(블랙 · 오른쪽 위 · 직접 쓴 문구 LEG DAY · 상단 고정 ·
    /// 끌어 옮기기 · 핀치 · 회전) · 날짜 스탬프 → 스탬프 화면 한 줄 메모(입력 시트) → 저장 → 캘린더 · 연속 기록 →
    /// 앱 재시작 후 유지 → 상세(종목 · 공유 · Apple 건강 버튼) → 스탬프 다시 열기(3개 · 자리 · 문구 · 색 · 고정 · 메모 그대로) →
    /// 상세 메모 고치기 → 삭제
    func testC1PhotoSaveRelaunchDetailDelete() throws {
        // 느린 러너에서 자정을 넘길 수 있다 → 컷은 처음 누른 날(recordDate)에 남으므로 캘린더 칸은 이 날짜로 확인한다
        let recordDate = Date()
        // 1.5: 기록 추가 미리보기에서 핀치로 구도를 맞춘 뒤(초기화도 확인) [다음] → 맞춘 구도로 구워 저장한다
        let (todayCell, startCount) = openNewCutEditor(recordDate: recordDate, adjustsFraming: true)
        let canvas = element("stamp.canvas")
        assertNewCutStartsEmpty()
        shot("stamp-start-empty")

        // 첫 스탬프 done → 캔버스 가운데 근처에 붙는다
        tapControl(element("stamp.group.phrase"))
        let done = element("stamp.preset.en.done")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "done 스탬프가 없어요")
        tapControl(done)
        XCTAssertTrue(element("stamp.item.0").waitForExistence(timeout: 15), "첫 스탬프(done)가 붙지 않았어요")
        XCTAssertTrue(waitFor { (self.element("stamp.item.0").value as? String ?? "").hasPrefix("가로 50% · 세로 42%") },
                      "첫 스탬프가 가운데(50% · 42%)에 붙지 않았어요: \(element("stamp.item.0").value as? String ?? "")")
        XCTAssertFalse(element("stamp.emptyHint").exists, "스탬프를 붙였는데 빈 안내가 남아 있어요")

        // no zero day 를 두 번째로 붙이고 블랙 · 오른쪽 위
        let noZero = element("stamp.preset.en.noZeroDay")
        XCTAssertTrue(noZero.waitForExistence(timeout: 10), "no zero day 스탬프가 없어요")
        tapControl(noZero)
        XCTAssertTrue(waitFor { noZero.isSelected }, "no zero day 가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.1").waitForExistence(timeout: 15), "두 번째 스탬프가 붙지 않았어요")
        XCTAssertTrue(element("stamp.item.0").exists, "처음 스탬프가 사라졌어요 (하나만 붙음)")
        tapControl(element("stamp.tone.black"))
        tapControl(element("stamp.position.topTrailing"))
        XCTAssertTrue(waitFor { self.element("stamp.position.topTrailing").isSelected }, "오른쪽 위가 선택되지 않았어요")
        XCTAssertTrue(waitFor { self.element("stamp.tone.black").isSelected }, "블랙이 선택되지 않았어요")

        // 문구 직접 쓰기: no zero day → LEG DAY (캔버스 · 붙인 스탬프 칩에 바로 보인다)
        let customField = element("stamp.customText")
        focusTextField(customField)
        XCTAssertTrue(typeText("LEG DAY\n", into: customField, expect: "LEG DAY"), "문구 칸에 쓴 글이 없어요: \(customField.value as? String ?? "")")
        XCTAssertTrue(waitForLabelContaining(element("stamp.item.1"), "LEG DAY", timeout: 45), "직접 쓴 문구가 캔버스에 보이지 않아요: \(element("stamp.item.1").label)")
        XCTAssertTrue(waitForLabelContaining(element("stamp.layer.1"), "LEG DAY", timeout: 45), "붙인 스탬프 칩에 직접 쓴 문구가 없어요")
        XCTAssertTrue(noZero.label == "no zero day", "목록 칩 이름까지 바뀌었어요: \(noZero.label)")
        // 상단 고정: no zero day 를 문구 탭 맨 앞으로 (다시 돌린 테스트에서도 고정된 상태로 맞춘다)
        if (noZero.value as? String) != "상단 고정" {
            tapControl(element("stamp.pinSelected"))
        }
        XCTAssertTrue(waitFor { (noZero.value as? String) == "상단 고정" }, "no zero day 가 상단 고정되지 않았어요")
        XCTAssertTrue(waitFor { noZero.frame.minX < self.element("stamp.preset.en.done").frame.minX }, "고정한 스탬프가 탭 맨 앞에 오지 않았어요")
        XCTAssertTrue(element("stamp.preset.en.done").label == "done", "done 끝에 마침표가 남아 있어요: \(element("stamp.preset.en.done").label)")
        shot("stamp-custom-pin")

        // 자유 이동: no zero day 를 캔버스 아래쪽 가운데로 끌어 옮긴다
        let moving = element("stamp.item.1")
        XCTAssertTrue(moving.waitForExistence(timeout: 10), "no zero day 가 캔버스에 없어요")
        let cornerValue = moving.value as? String ?? ""
        moving.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(forDuration: 0.3, thenDragTo: canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.86)))
        XCTAssertTrue(waitFor { (moving.value as? String ?? "") != cornerValue }, "끌어도 스탬프가 움직이지 않았어요: \(cornerValue)")
        XCTAssertTrue(waitFor { !self.element("stamp.position.topTrailing").isSelected }, "옮긴 뒤에도 오른쪽 위로 표시돼요")
        XCTAssertTrue(waitFor { self.element("stamp.layer.1").isSelected }, "끈 스탬프가 선택돼 있지 않아요")
        print("[uitest] moved: \(cornerValue) -> \(moving.value as? String ?? "")")

        // 두 손가락: 핀치로 키우고 돌린다 (선택한 스탬프에만 적용)
        moving.pinch(withScale: 1.8, velocity: 1.5)
        XCTAssertTrue(waitFor { !(moving.value as? String ?? "").contains("크기 100%") }, "핀치로 크기가 바뀌지 않았어요: \(moving.value as? String ?? "")")
        moving.rotate(CGFloat.pi / 4, withVelocity: 1.0)
        XCTAssertTrue(waitFor { !(moving.value as? String ?? "").contains("회전 0°") }, "두 손가락 회전으로 각도가 바뀌지 않았어요: \(moving.value as? String ?? "")")
        let movedValue = moving.value as? String ?? ""
        print("[uitest] pinched and rotated: \(movedValue)")
        shot("stamp-moved")

        // 날짜 탭: 한글 날짜 스티커를 세 번째로 붙인다 (종목 스티커 탭은 빠짐).
        // 격자(스티커) 탭이 아닌 한 줄 탭을 마지막으로 남겨야, 다시 연 편집기(마지막 스탬프의 탭으로 시작)에서
        // 고르기 칸을 끌 때 격자 칸이 눌려 스탬프가 더 붙지 않는다 (PR #40 첫 실행: 기분 스티커 → 다시 열었더니 14개).
        // 날짜 줄은 가로 스크롤이라 처음부터 화면 안에 있는 맨 앞 칸(한글)을 쓴다 (date.only 는 x 395 — 화면 밖, 둘째 실행 :194)
        tapControl(element("stamp.group.dateSport"))
        let koreanDate = element("stamp.preset.date.korean")
        XCTAssertTrue(koreanDate.waitForExistence(timeout: 10), "날짜 탭에 한글 날짜 스티커가 없어요")
        tapControl(koreanDate)
        XCTAssertTrue(waitFor { koreanDate.isSelected }, "한글 날짜 스티커가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.2").waitForExistence(timeout: 15), "세 번째 스탬프(날짜)가 붙지 않았어요")
        XCTAssertEqual(element("stamp.item.1").value as? String, movedValue, "날짜 스탬프를 붙였는데 no zero day 가 바뀌었어요")

        // 한 줄 메모: 스탬프 화면의 메모 카드를 누르면 입력 시트가 뜬다 → [완료] 후 [저장] 하면 스탬프와 함께 저장된다 (상세에서 확인)
        let editorMemo = element("stamp.memo")
        tapControl(editorMemo)
        let editorMemoField = element("stamp.memoField")
        XCTAssertTrue(editorMemoField.waitForExistence(timeout: 15), "스탬프 화면에서 메모 입력 시트가 열리지 않았어요")
        focusTextField(editorMemoField, inStampControls: false)
        XCTAssertTrue(typeText("스탬프 메모", into: editorMemoField, expect: "스탬프 메모"),
                      "메모 입력 시트에 쓴 글이 없어요: \(editorMemoField.value as? String ?? "")")
        shot("stamp-memo")
        element("stamp.memoDone").tap()
        XCTAssertTrue(waitFor { !editorMemoField.exists }, "[완료] 를 눌러도 메모 입력 시트가 닫히지 않았어요")
        XCTAssertTrue(waitForLabelContaining(editorMemo, "스탬프 메모", timeout: 15), "스탬프 화면 메모 카드에 쓴 글이 없어요: \(editorMemo.label)")

        let save = element("stamp.save")
        XCTAssertTrue(save.waitForExistence(timeout: 15), "스탬프 화면의 저장 버튼이 없어요")
        XCTAssertTrue(save.isEnabled, "스탬프 화면의 저장 버튼이 꺼져 있어요")
        save.tap()

        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 60), "저장 후 홈으로 돌아오지 않았어요")
        XCTAssertTrue(waitForLabelContaining(todayCell, "기록 있음", timeout: 60), "오늘 칸에 기록이 없어요: \(todayCell.label)")
        XCTAssertEqual(cutCount(), startCount + 1, "컷 수가 1 늘지 않았어요")
        // 오늘 남겼으니 연속 기록이 보인다 (오늘부터 센다)
        XCTAssertTrue(waitForLabelContaining(element("home.streak"), "일 연속", timeout: 15), "저장 후 연속 기록 배지가 없어요")
        shot("home-saved")

        // 앱을 완전히 껐다 켜도 남아 있는지
        app.terminate()
        app.launch()
        let relaunchedCell = element("calendar.day.\(Self.todayKey(recordDate))")
        XCTAssertTrue(relaunchedCell.waitForExistence(timeout: 30))
        XCTAssertTrue(waitForLabelContaining(relaunchedCell, "기록 있음", timeout: 15), "다시 켜니 기록이 사라졌어요")
        XCTAssertEqual(cutCount(), startCount + 1, "다시 켠 뒤 컷 수가 달라요")
        shot("home-after-relaunch")

        // 상세 → 스탬프 확인 → 삭제
        relaunchedCell.tap()
        let detailDate = element("detail.date")
        XCTAssertTrue(detailDate.waitForExistence(timeout: 15), "상세 화면이 열리지 않았어요")
        // 1.5: 종목은 정보 줄의 버튼(`detail.category`) — 라벨에 고른 종목이 보인다
        let categoryButton = element("detail.category")
        XCTAssertTrue(categoryButton.waitForExistence(timeout: 15), "상세에 종목 버튼이 없어요")
        XCTAssertTrue(categoryButton.label.contains("헬스"), "고른 종목(헬스)이 상세에 없어요: \(categoryButton.label)")
        XCTAssertTrue(element("detail.share").exists, "9:16 저장/공유 버튼이 없어요")
        // Apple 건강 버튼은 보이기만 확인한다 (누르지 않는다 — 시뮬레이터에서는 HealthKit 을 검증하지 않는다)
        XCTAssertTrue(element("detail.healthImport").exists, "Apple 건강에서 운동 불러오기 버튼이 없어요")
        XCTAssertFalse(element("detail.healthMetrics").exists, "불러오지 않은 운동 데이터가 보여요")
        element("detail.editStamp").tap()
        XCTAssertTrue(element("stamp.item.2").waitForExistence(timeout: 15), "저장한 스탬프 3개가 남아 있지 않아요")
        XCTAssertFalse(element("stamp.item.3").exists, "저장하지 않은 스탬프가 나타났어요")
        XCTAssertEqual(element("stamp.item.1").value as? String, movedValue, "옮기고 키우고 돌린 no zero day 가 그대로 저장되지 않았어요")
        XCTAssertTrue(element("stamp.item.1").label.contains("LEG DAY"), "직접 쓴 문구가 저장되지 않았어요: \(element("stamp.item.1").label)")
        tapControl(element("stamp.layer.1"))
        tapControl(element("stamp.group.phrase"))
        XCTAssertTrue(element("stamp.preset.en.noZeroDay").waitForExistence(timeout: 15), "스탬프 바꾸기 화면이 열리지 않았어요")
        XCTAssertTrue(waitFor { self.element("stamp.preset.en.noZeroDay").isSelected }, "저장한 스탬프(no zero day)가 남아 있지 않아요")
        XCTAssertTrue(element("stamp.tone.black").isSelected, "저장한 색(블랙)이 남아 있지 않아요")
        XCTAssertEqual(element("stamp.customText").value as? String, "LEG DAY", "문구 칸에 저장한 문구가 없어요")
        XCTAssertEqual(element("stamp.preset.en.noZeroDay").value as? String, "상단 고정", "상단 고정이 남아 있지 않아요")
        // 다시 열면 저장한 메모도 그대로 (스탬프 화면 아래 메모 카드)
        XCTAssertTrue(waitForLabelContaining(element("stamp.memo"), "스탬프 메모", timeout: 15), "다시 연 스탬프 화면에 저장한 메모가 없어요: \(element("stamp.memo").label)")
        XCTAssertTrue(element("stamp.healthImport").exists, "다시 연 스탬프 화면에 Apple 건강 버튼이 없어요")
        // 고르기만 하고 바꾼 것이 없으면 확인 없이 바로 돌아간다
        element("stamp.back").tap()
        XCTAssertTrue(detailDate.waitForExistence(timeout: 15), "스탬프 화면에서 상세로 돌아오지 않았어요")
        XCTAssertFalse(app.alerts["저장하지 않고 나갈까요?"].exists, "바꾼 것이 없는데 나가기 확인이 떴어요")
        // 한 줄 메모: 스탬프 화면에서 쓴 메모가 상세에 보이고, 눌러서 고쳐 저장할 수도 있다
        let memo = element("detail.memo")
        XCTAssertTrue(memo.waitForExistence(timeout: 15), "상세에 한 줄 메모 칸이 없어요")
        XCTAssertTrue(waitForLabelContaining(memo, "스탬프 메모", timeout: 15), "스탬프 화면에서 쓴 메모가 상세에 보이지 않아요: \(memo.label)")
        memo.tap()
        let memoField = element("detail.memoField")
        XCTAssertTrue(memoField.waitForExistence(timeout: 15), "메모 입력칸이 열리지 않았어요")
        if (memoField.value(forKey: "hasKeyboardFocus") as? Bool) != true { memoField.tap() }
        XCTAssertTrue(typeText("하체 끝", into: memoField, expect: "하체 끝"), "상세 메모 칸에 쓴 글이 없어요: \(memoField.value as? String ?? "")")
        shot("detail-memo-edit")
        element("detail.memoSave").tap()
        XCTAssertTrue(waitForLabelContaining(memo, "하체 끝", timeout: 15), "저장한 메모가 상세에 보이지 않아요: \(memo.label)")
        shot("detail")

        // 1.5 종목 바꾸기: 종목 버튼 → 기록 추가와 같은 종목 고르기 시트 → 러닝 → 바로 저장되고 시트가 닫힌다
        XCTAssertTrue(waitFor { categoryButton.isHittable }, "종목 버튼을 누를 수 없어요")
        categoryButton.tap()
        let runningChip = element("addCut.category.running")
        XCTAssertTrue(runningChip.waitForExistence(timeout: 15), "종목 버튼을 눌러도 종목 고르기 시트가 열리지 않았어요")
        XCTAssertTrue(element("addCut.category.gym").isSelected, "종목 시트에 지금 종목(헬스)이 골라져 있지 않아요")
        shot("detail-category-sheet")
        XCTAssertTrue(waitFor { runningChip.isHittable }, "종목 시트의 러닝 칩을 누를 수 없어요")
        runningChip.tap()
        XCTAssertTrue(waitFor { !runningChip.exists }, "종목을 골라도 시트가 닫히지 않았어요")
        XCTAssertTrue(waitForLabelContaining(categoryButton, "러닝", timeout: 15), "바꾼 종목(러닝)이 상세에 보이지 않아요: \(categoryButton.label)")
        XCTAssertFalse(categoryButton.label.contains("헬스"), "종목을 바꿨는데 헬스가 남아 있어요: \(categoryButton.label)")
        // 메모 · 스탬프는 그대로 (종목만 바뀐다)
        XCTAssertTrue(memo.label.contains("하체 끝"), "종목을 바꿨더니 메모가 바뀌었어요: \(memo.label)")
        shot("detail-category-changed")
        // 상세를 닫으면 달력 칸에도 새 종목 — 다시 열어 삭제한다
        element("detail.close").tap()
        XCTAssertTrue(waitForLabelContaining(relaunchedCell, "러닝", timeout: 15), "바꾼 종목이 달력 칸에 없어요: \(relaunchedCell.label)")
        XCTAssertFalse(relaunchedCell.label.contains("헬스"), "달력 칸에 예전 종목이 남아 있어요: \(relaunchedCell.label)")
        relaunchedCell.tap()
        XCTAssertTrue(detailDate.waitForExistence(timeout: 15), "상세 화면이 다시 열리지 않았어요")
        XCTAssertTrue(waitForLabelContaining(element("detail.category"), "러닝", timeout: 15), "다시 연 상세에 바꾼 종목이 없어요")

        deleteFromDetail()
        XCTAssertTrue(waitForLabelContaining(relaunchedCell, "기록 없음", timeout: 15), "삭제해도 오늘 칸에 기록이 남아 있어요")
        XCTAssertEqual(cutCount(), startCount, "삭제 후 컷 수가 그대로예요")
        shot("home-deleted")
    }

    // MARK: - C2 스탬프 편집 둘러보기 (저장하지 않음)

    /// 사진 고르기 → 빈 상태 → 날짜 스탬프 붙이기 · 양식 바꾸기 · 지우기(빈 상태 · 색/위치 비활성) → 운동 기록 탭(1.3) · 메모 탭(1.3) →
    /// done · 스와이프 뒤로가기 막힘 · 나가기 확인(계속 편집) → 한글 · 스티커(기분 · 효과 · 데코 · 블롭) · 종목 · 포인트 색 · 날짜(오늘) 탭 →
    /// 붙인 스탬프 칩 · × 삭제 → 프레임 3종 → [뒤로] → 나가기 → 기록 추가 닫기 (기록이 생기지 않는다)
    func testC2StampEditorTour() throws {
        let recordDate = Date()
        let (todayCell, startCount) = openNewCutEditor(recordDate: recordDate)
        let canvas = element("stamp.canvas")
        assertNewCutStartsEmpty()
        shot("stamp-start-empty")
        // 날짜 탭: 날짜 스티커(한글)를 누르면 하나 붙고, 다른 날짜 양식을 누르면 그 날짜 스탬프가 바뀐다 (하나 더 붙지 않고 자리 · 크기 그대로)
        // (날짜 줄은 가로 스크롤 — 앞쪽 좁은 스티커 칸(한글 · 영문 짧게 · 영문 길게)만 처음부터 화면 안에 있다)
        tapControl(element("stamp.group.dateSport"))
        let koreanDate = element("stamp.preset.date.korean")
        XCTAssertTrue(koreanDate.waitForExistence(timeout: 10), "한글 날짜 스티커가 없어요")
        XCTAssertFalse(koreanDate.isSelected, "새 컷인데 날짜 양식이 미리 골라져 있어요")
        tapControl(koreanDate)
        let dateStamp = element("stamp.item.0")
        XCTAssertTrue(dateStamp.waitForExistence(timeout: 15), "한글 날짜 스티커를 눌러도 붙지 않았어요")
        XCTAssertTrue(waitFor { koreanDate.isSelected }, "붙인 한글 날짜가 선택되지 않았어요")
        XCTAssertTrue(waitFor { dateStamp.label.contains("월") }, "붙은 스탬프가 한글 날짜가 아니에요: \(dateStamp.label)")
        XCTAssertFalse(element("stamp.item.1").exists, "날짜 스탬프가 하나보다 많이 붙었어요")
        XCTAssertFalse(element("stamp.emptyHint").exists, "날짜 스탬프를 붙였는데 빈 안내가 보여요")
        let defaultValue = dateStamp.value as? String ?? ""
        let enShortDate = element("stamp.preset.date.enShort")
        tapControl(enShortDate)
        XCTAssertTrue(waitFor { enShortDate.isSelected }, "영문 짧은 날짜로 바뀌지 않았어요")
        XCTAssertTrue(waitFor { !self.element("stamp.item.0").label.contains("월") }, "날짜 스탬프 양식이 바뀌지 않았어요: \(element("stamp.item.0").label)")
        XCTAssertFalse(element("stamp.item.1").exists, "날짜 양식을 바꿨는데 스탬프가 하나 더 붙었어요")
        XCTAssertEqual(element("stamp.item.0").value as? String, defaultValue, "날짜 양식을 바꾸니 자리 · 크기 · 회전이 바뀌었어요")
        // 지울 수도 있다 → 빈 상태
        tapControl(element("stamp.deleteSelected"))
        XCTAssertTrue(element("stamp.emptyHint").waitForExistence(timeout: 15), "날짜 스탬프를 지워도 빈 안내가 없어요")
        XCTAssertFalse(element("stamp.item.0").exists, "새 컷인데 캔버스에 스탬프가 있어요")
        XCTAssertFalse(element("stamp.tone.black").isEnabled, "스탬프가 없는데 색 버튼이 켜져 있어요")
        XCTAssertFalse(element("stamp.position.topTrailing").isEnabled, "스탬프가 없는데 빠른 위치 버튼이 켜져 있어요")
        XCTAssertTrue(element("stamp.save").isEnabled, "스탬프가 없어도 저장 버튼은 켜져 있어야 해요")
        // 운동 기록 탭 (1.3): 날짜 다음 탭 · 양식 칩. 시뮬레이터는 Apple 건강 값이 없으니 붙이면 양식 이름(흐린 안내)만 보이고, 지우면 다시 빈 상태
        tapControl(element("stamp.group.metrics"))
        let metricsLine = element("stamp.preset.metrics.line")
        XCTAssertTrue(metricsLine.waitForExistence(timeout: 15), "운동 기록 탭에 한 줄 양식이 없어요")
        XCTAssertTrue(element("stamp.preset.metrics.stack").exists, "운동 기록 탭에 두 줄 양식이 없어요")
        tapControl(metricsLine)
        let metricsStamp = element("stamp.item.0")
        XCTAssertTrue(waitForLabelContaining(metricsStamp, "한 줄", timeout: 20), "운동 기록 스탬프가 붙지 않았어요: \(metricsStamp.label)")
        XCTAssertFalse(element("stamp.item.1").exists, "운동 기록 스탬프가 하나보다 많이 붙었어요")
        shot("stamp-metrics-empty")
        tapControl(element("stamp.deleteSelected"))
        XCTAssertTrue(element("stamp.emptyHint").waitForExistence(timeout: 15), "운동 기록 스탬프를 지워도 빈 안내가 없어요")
        // 메모 탭 (1.3): 운동 기록 다음 탭 · 양식 칩 세 개. 메모 스탬프는 저절로 붙지 않는다 (빈 안내 그대로)
        tapControl(element("stamp.group.memo"))
        XCTAssertTrue(element("stamp.preset.memo.plain").waitForExistence(timeout: 15), "메모 탭에 기본 양식이 없어요")
        XCTAssertTrue(element("stamp.preset.memo.label").exists && element("stamp.preset.memo.quote").exists, "메모 탭 양식이 모자라요")
        XCTAssertTrue(element("stamp.emptyHint").exists, "메모 탭을 열기만 했는데 스탬프가 붙었어요")
        shot("stamp-empty")
        // 첫 스탬프 done → 캔버스 가운데 근처에 붙는다
        tapControl(element("stamp.group.phrase"))
        let done = element("stamp.preset.en.done")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "done 스탬프가 없어요")
        tapControl(done)
        XCTAssertTrue(element("stamp.item.0").waitForExistence(timeout: 15), "첫 스탬프(done)가 붙지 않았어요")
        XCTAssertTrue(waitFor { (self.element("stamp.item.0").value as? String ?? "").hasPrefix("가로 50% · 세로 42%") },
                      "첫 스탬프가 가운데(50% · 42%)에 붙지 않았어요: \(element("stamp.item.0").value as? String ?? "")")
        XCTAssertFalse(element("stamp.emptyHint").exists, "스탬프를 붙였는데 빈 안내가 남아 있어요")

        // 스와이프 뒤로가기는 꺼져 있다: 왼쪽 끝에서 오른쪽으로 밀어도 편집 화면 · 붙인 스탬프 그대로
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.005, dy: 0.25))
            .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.25)))
        XCTAssertTrue(canvas.waitForExistence(timeout: 15), "스와이프 뒤로가기로 편집 화면을 떠났어요")
        XCTAssertTrue(element("stamp.item.0").exists, "스와이프 뒤 붙인 스탬프가 사라졌어요")
        // [뒤로]: 바뀐 내용이 있으면 확인 알림 → 계속 편집
        let back = element("stamp.back")
        XCTAssertTrue(back.waitForExistence(timeout: 10), "스탬프 화면에 뒤로 버튼이 없어요")
        back.tap()
        let leaveAlert = app.alerts["저장하지 않고 나갈까요?"]
        XCTAssertTrue(leaveAlert.waitForExistence(timeout: 15), "바뀐 내용이 있는데 나가기 확인이 뜨지 않았어요")
        XCTAssertTrue(leaveAlert.buttons["나가기"].exists && leaveAlert.buttons["계속 편집"].exists, "확인 알림 버튼이 달라요")
        shot("stamp-leave-confirm")
        leaveAlert.buttons["계속 편집"].tap()
        XCTAssertTrue(waitFor { !leaveAlert.exists }, "계속 편집을 눌러도 알림이 닫히지 않았어요")
        XCTAssertTrue(canvas.exists && element("stamp.item.0").exists, "계속 편집인데 편집 화면 · 스탬프가 사라졌어요")
        let noZero = element("stamp.preset.en.noZeroDay")
        XCTAssertTrue(noZero.waitForExistence(timeout: 10), "no zero day 스탬프가 없어요")
        tapControl(noZero)
        XCTAssertTrue(waitFor { noZero.isSelected }, "no zero day 가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.1").waitForExistence(timeout: 15), "두 번째 스탬프가 붙지 않았어요")
        XCTAssertTrue(element("stamp.item.0").exists, "처음 스탬프가 사라졌어요 (하나만 붙음)")
        tapControl(element("stamp.tone.black"))
        tapControl(element("stamp.position.topTrailing"))
        XCTAssertTrue(waitFor { self.element("stamp.position.topTrailing").isSelected }, "오른쪽 위가 선택되지 않았어요")
        // 탭은 한 줄 5개 (날짜 · 문구 · 운동 기록 · 메모 · 스티커). 종목 · 한글 · ENGLISH 탭은 없다
        for tabID in ["dateSport", "phrase", "metrics", "memo", "sticker"] {
            XCTAssertTrue(element("stamp.group.\(tabID)").exists, "스탬프 추가 탭(\(tabID))이 없어요")
        }
        for gone in ["sport", "korean", "english"] {
            XCTAssertFalse(element("stamp.group.\(gone)").exists, "없어진 탭(\(gone))이 남아 있어요")
        }
        // 문구 탭: ENGLISH 다음 한글이 한 줄로 이어진다
        tapControl(element("stamp.group.phrase"))
        XCTAssertTrue(element("stamp.preset.ko.todayCut").waitForExistence(timeout: 10), "문구 탭에 한글 스탬프가 없어요")
        XCTAssertTrue(element("stamp.preset.en.done").exists && element("stamp.preset.en.stillMoving").exists, "문구 탭에 영문 스탬프가 없어요")
        XCTAssertLessThan(element("stamp.preset.en.done").frame.minX, element("stamp.preset.ko.todayCut").frame.minX, "문구 탭이 영문 → 한글 순이 아니에요")
        XCTAssertTrue(element("stamp.preset.ko.monthCount").exists, "이번 달 N번째 스탬프가 없어요")
        XCTAssertTrue(element("stamp.preset.ko.ounwan").label == "오운완", "오운완 끝에 마침표가 남아 있어요: \(element("stamp.preset.ko.ounwan").label)")
        shot("stamp-editor")

        // 스티커 탭: 기분 · 블롭 · 효과 · 데코 묶음 칩. 처음은 기분 (기존 기분 스티커 7종 + 표정 · 손 두들)
        tapControl(element("stamp.group.sticker"))
        XCTAssertTrue(element("stamp.preset.st.shock").waitForExistence(timeout: 10), "스티커 목록이 없어요")
        XCTAssertTrue(waitFor { self.element("stamp.shelf.mood").isSelected }, "스티커 탭이 기분 묶음으로 시작하지 않았어요")
        for mood in ["shock", "thumbsUp", "love", "sad", "laugh", "burning", "proud", "smile", "heartEyes"] {
            XCTAssertTrue(element("stamp.preset.st.\(mood)").exists, "기분 스티커(\(mood))가 없어요")
        }
        // 효과 묶음: 방전 배터리 1% 를 세 번째로 붙인다 + 만화 효과 두들
        tapControl(element("stamp.shelf.effect"))
        let battery = element("stamp.preset.st.battery")
        XCTAssertTrue(battery.waitForExistence(timeout: 10), "효과 묶음에 배터리 스티커가 없어요")
        XCTAssertTrue(element("stamp.preset.st.fxSweat").exists, "효과 두들(땀방울)이 없어요")
        XCTAssertFalse(element("stamp.preset.st.shock").exists, "효과 묶음에 기분 스티커가 섞여 있어요")
        tapControl(battery)
        XCTAssertTrue(waitFor { battery.isSelected }, "배터리 스티커가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.2").waitForExistence(timeout: 15), "세 번째 스탬프가 붙지 않았어요")
        shot("stamp-sticker")
        // 데코 묶음: 기존 픽셀 하트 + 하트 · 별 두들
        tapControl(element("stamp.shelf.deco"))
        XCTAssertTrue(element("stamp.preset.st.pixelHeart").waitForExistence(timeout: 10), "픽셀 하트 스티커가 없어요")
        XCTAssertTrue(element("stamp.preset.st.starsTrio").exists, "데코 두들(별 셋)이 없어요")
        shot("stamp-sticker-deco")
        // 블롭 묶음: 말랑한 표정 블롭 (기분 · 데코 스티커는 안 섞인다)
        tapControl(element("stamp.shelf.blob"))
        XCTAssertTrue(element("stamp.preset.st.blobSmile").waitForExistence(timeout: 10), "블롭 묶음에 활짝 블롭이 없어요")
        // 목록은 화면에 보이는 칸만 만든다 → 맨 윗줄 블롭으로 확인 (뒤쪽 악마 · 선글라스는 스크롤해야 생긴다)
        XCTAssertTrue(element("stamp.preset.st.blobDazed").exists, "블롭 묶음에 멍한 블롭이 없어요")
        XCTAssertFalse(element("stamp.preset.st.starsTrio").exists, "블롭 묶음에 데코 스티커가 섞여 있어요")
        shot("stamp-sticker-blob")

        // 문구 탭에서 done 을 네 번째로 한 번 더 붙인다 (같은 문구를 여러 번 붙일 수 있다)
        tapControl(element("stamp.group.phrase"))
        let doneAgain = element("stamp.preset.en.done")
        XCTAssertTrue(doneAgain.waitForExistence(timeout: 10), "문구 탭에 done 이 없어요")
        tapControl(doneAgain)
        XCTAssertTrue(waitFor { doneAgain.isSelected }, "done 스탬프가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.3").waitForExistence(timeout: 15), "네 번째 스탬프가 붙지 않았어요")
        shot("stamp-phrase")
        // 포인트 색: 네온 라임을 고르면 라임 칩만 선택 (8색 + 직접 고르기)
        tapControl(element("stamp.color.lime"))
        XCTAssertTrue(waitFor { self.element("stamp.color.lime").isSelected }, "네온 라임이 선택되지 않았어요")
        XCTAssertFalse(element("stamp.tone.white").isSelected, "라임을 골랐는데 화이트도 선택돼 있어요")
        for color in ["coral", "sky", "yellow", "orange", "lavender", "custom"] {
            XCTAssertTrue(element("stamp.color.\(color)").exists, "색 칩(\(color))이 없어요")
        }
        shot("stamp-color-lime")
        // 선택한 스탬프만 블랙으로 바꾼다
        tapControl(element("stamp.tone.black"))
        XCTAssertTrue(waitFor { self.element("stamp.tone.black").isSelected }, "블랙으로 다시 바뀌지 않았어요")

        // 날짜 탭: 기록하는 날(오늘)의 날짜가 자동으로 들어간다 (숫자 · 한글 · 영문)
        tapControl(element("stamp.group.dateSport"))
        let dateOnly = element("stamp.preset.date.only")
        XCTAssertTrue(dateOnly.waitForExistence(timeout: 10), "날짜만 스탬프가 없어요")
        let dateLine = DateFormatter()
        dateLine.locale = Locale(identifier: "en_US_POSIX")
        dateLine.dateFormat = "yyyy.MM.dd EEE"
        let todayLine = dateLine.string(from: recordDate).uppercased()
        XCTAssertTrue(waitForLabelContaining(dateOnly, todayLine, timeout: 15), "날짜만 스탬프에 오늘 날짜가 없어요: \(dateOnly.label)")
        // 날짜 + 종목 (두 줄 배지 양식)
        XCTAssertTrue(element("stamp.preset.date.sport").exists, "날짜 + 종목 스탬프가 없어요")
        let shortDate = DateFormatter()
        shortDate.locale = Locale(identifier: "en_US_POSIX")
        shortDate.dateFormat = "MMM d"
        let enShort = element("stamp.preset.date.enShort")
        XCTAssertTrue(waitForLabelContaining(enShort, shortDate.string(from: recordDate).uppercased(), timeout: 15), "영문 날짜 스티커가 오늘이 아니에요: \(enShort.label)")
        let parts = Self.calendar.dateComponents([.month, .day], from: recordDate)
        let korean = element("stamp.preset.date.korean")
        XCTAssertTrue(waitForLabelContaining(korean, "\(parts.month ?? 0)월 \(parts.day ?? 0)일", timeout: 15), "한글 날짜 스티커가 오늘이 아니에요: \(korean.label)")
        let enLong = element("stamp.preset.date.enLong")
        tapControl(enLong)
        XCTAssertTrue(waitFor { enLong.isSelected }, "영문 날짜 스티커가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.item.4").waitForExistence(timeout: 15), "다섯 번째 스탬프가 붙지 않았어요")
        shot("stamp-date")

        // 붙인 스탬프 칩으로 no zero day(2번째)를 다시 고르면 그 스탬프의 색 · 위치가 그대로다
        tapControl(element("stamp.layer.1"))
        XCTAssertTrue(waitFor { self.element("stamp.layer.1").isSelected }, "2번째 스탬프가 선택되지 않았어요")
        tapControl(element("stamp.group.phrase"))
        XCTAssertTrue(noZero.waitForExistence(timeout: 10), "문구 탭에 no zero day 가 없어요")
        XCTAssertTrue(waitFor { noZero.isSelected }, "고른 스탬프가 no zero day 가 아니에요")
        XCTAssertTrue(element("stamp.tone.black").isSelected && element("stamp.position.topTrailing").isSelected, "색 · 위치가 바뀌었어요")
        XCTAssertTrue(element("stamp.preset.en.done").label == "done", "done 끝에 마침표가 남아 있어요: \(element("stamp.preset.en.done").label)")
        let noZeroValue = element("stamp.item.1").value as? String ?? ""

        // 개별 삭제: 배터리(3번째)를 골라 캔버스의 × 로 지운다 → 4개 남는다
        tapControl(element("stamp.layer.2"))
        XCTAssertTrue(waitFor { self.element("stamp.layer.2").isSelected }, "3번째 스탬프가 선택되지 않았어요")
        XCTAssertTrue(element("stamp.layer.2").label.contains("방전"), "3번째가 배터리 스티커가 아니에요: \(element("stamp.layer.2").label)")
        let delete = element("stamp.delete")
        XCTAssertTrue(delete.waitForExistence(timeout: 10), "선택한 스탬프의 × 버튼이 없어요")
        delete.tap()
        XCTAssertTrue(waitFor { !self.element("stamp.item.4").exists && self.element("stamp.item.3").exists }, "× 로 하나만 지워지지 않았어요")
        XCTAssertFalse(element("stamp.layer.2").label.contains("방전"), "배터리 스티커가 지워지지 않았어요")
        XCTAssertEqual(element("stamp.item.1").value as? String, noZeroValue, "다른 스탬프를 지웠는데 no zero day 가 바뀌었어요")
        shot("stamp-english")

        // 프레임 스탬프 3종 (화면 전체 템플릿, 지금은 누구나 고를 수 있다): 하나씩 얹어 캡처하고 '없음'으로 되돌린다
        for frame in ["editorial", "sportsData", "retroFilm"] {
            let tile = element("stamp.preset.frame.\(frame)")
            tapControl(tile)
            XCTAssertTrue(waitFor { tile.isSelected }, "프레임(\(frame))이 선택되지 않았어요")
            XCTAssertTrue(element("stamp.frame").waitForExistence(timeout: 15), "캔버스에 프레임(\(frame))이 보이지 않아요")
            XCTAssertTrue(element("stamp.item.3").exists, "프레임을 얹었더니 다른 스탬프가 사라졌어요")
            shot("stamp-frame-\(frame)")
        }
        tapControl(element("stamp.frame.none"))
        XCTAssertTrue(waitFor { !self.element("stamp.frame").exists }, "'없음'을 눌러도 프레임이 남아 있어요")
        XCTAssertFalse(element("stamp.item.4").exists, "프레임을 뺐는데 스탬프 수가 늘었어요")
        XCTAssertEqual(element("stamp.item.1").value as? String, noZeroValue, "프레임을 넣고 빼는 동안 no zero day 가 바뀌었어요")

        // 저장하지 않고 나가기: [뒤로] → 확인 알림 [나가기] → 기록 추가 화면 → 닫기 → 기록이 생기지 않는다
        element("stamp.back").tap()
        XCTAssertTrue(leaveAlert.waitForExistence(timeout: 15), "바뀐 내용이 있는데 나가기 확인이 뜨지 않았어요")
        leaveAlert.buttons["나가기"].tap()
        XCTAssertTrue(element("addCut.next").waitForExistence(timeout: 15), "나가기 후 기록 추가 화면으로 돌아오지 않았어요")
        element("addCut.close").tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "닫아도 홈으로 돌아오지 않았어요")
        XCTAssertTrue(waitForLabelContaining(todayCell, "기록 없음", timeout: 15), "저장하지 않았는데 오늘 칸에 기록이 생겼어요: \(todayCell.label)")
        XCTAssertEqual(cutCount(), startCount, "저장하지 않았는데 컷 수가 바뀌었어요")
        shot("home-not-saved")
    }

    // MARK: - C3 월간 결산 영상

    /// 사진 고르기 → done 스탬프 하나만 붙여 저장 → 월간 결산 옵션(오디오 · 스티커 표시 기본 켬 · 날짜 옵션 없음) →
    /// 영상 만들기(배경 내보내기 · `-fastRecapExport`) → 완성(사진첩 저장 · SNS 공유) → 닫기 → 테스트 기록 삭제
    func testC3MonthlyRecapVideo() throws {
        let recordDate = Date()
        let (todayCell, startCount) = openNewCutEditor(recordDate: recordDate)
        XCTAssertTrue(element("stamp.emptyHint").waitForExistence(timeout: 15), "새 컷인데 빈 안내가 없어요")
        tapControl(element("stamp.group.phrase"))
        let done = element("stamp.preset.en.done")
        XCTAssertTrue(done.waitForExistence(timeout: 10), "done 스탬프가 없어요")
        tapControl(done)
        XCTAssertTrue(element("stamp.item.0").waitForExistence(timeout: 15), "done 스탬프가 붙지 않았어요")
        let save = element("stamp.save")
        XCTAssertTrue(save.waitForExistence(timeout: 15) && save.isEnabled, "스탬프 화면의 저장 버튼이 꺼져 있어요")
        save.tap()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 60), "저장 후 홈으로 돌아오지 않았어요")
        XCTAssertTrue(waitForLabelContaining(todayCell, "기록 있음", timeout: 60), "오늘 칸에 기록이 없어요: \(todayCell.label)")
        XCTAssertEqual(cutCount(), startCount + 1, "컷 수가 1 늘지 않았어요")

        // 월간 결산 영상 만들기 (인트로 + 사진 1컷)
        let recap = element("home.recapPreview")
        XCTAssertTrue(waitFor { recap.isEnabled }, "컷이 있는데 결산 배너가 꺼져 있어요")
        recap.tap()
        let make = element("recap.make")
        XCTAssertTrue(make.waitForExistence(timeout: 15), "월간 결산 화면이 열리지 않았어요")
        XCTAssertTrue(element("recap.audio.original").exists && element("recap.audio.muted").exists, "오디오 선택(현장 소리/무음)이 없어요")
        // 붙였던 스티커 그대로 표시: 기본 켬
        let showStamps = element("recap.showStamps")
        XCTAssertTrue(showStamps.exists, "붙였던 스티커 그대로 표시 옵션이 없어요")
        // 컷마다 날짜 스탬프 옵션은 없앴다 (날짜는 편집 화면에서 붙인 스탬프로만)
        XCTAssertFalse(element("recap.showDates").exists, "컷마다 날짜 스탬프 옵션이 남아 있어요")
        XCTAssertEqual(showStamps.value as? String, "1", "붙였던 스티커 그대로 표시가 기본으로 켜져 있지 않아요")
        shot("recap-options")
        make.tap()
        let outcome = waitForRecapVideo(timeout: 300)
        XCTAssertTrue(outcome.done, "월간 영상을 만들지 못했어요: \(outcome.detail)")
        XCTAssertTrue(app.buttons["recap.share"].exists, "SNS 공유 버튼이 없어요")
        XCTAssertFalse(app.alerts.firstMatch.exists, "영상 만들기에서 오류 알림이 떴어요: \(app.alerts.firstMatch.label)")
        shot("recap-made")
        element("recap.close").tap()
        XCTAssertTrue(waitFor { !self.element("recap.close").exists }, "결산 화면이 닫히지 않았어요")

        deleteCut(in: todayCell)
        XCTAssertEqual(cutCount(), startCount, "삭제 후 컷 수가 그대로예요")
        shot("home-deleted")
    }

    // MARK: - C 공통

    /// 앱을 켜고 오늘 칸을 비운 뒤(이전 실행이 남긴 테스트 기록) → 기록 추가 → 헬스 → 사진첩 첫 사진 → [다음] → 스탬프 편집 화면까지.
    /// 오늘 칸(recordDate 기준)과 시작할 때 컷 수를 돌려준다. C1 · C2 · C3 가 각자 처음부터 부른다 (실패하면 그 테스트만 다시 돈다).
    private func openNewCutEditor(
        recordDate: Date, adjustsFraming: Bool = false, file: StaticString = #filePath, line: UInt = #line
    ) -> (XCUIElement, Int) {
        app.launch()
        let todayCell = element("calendar.day.\(Self.todayKey(recordDate))")
        XCTAssertTrue(todayCell.waitForExistence(timeout: 30), "캘린더에 오늘 칸이 없어요", file: file, line: line)
        if todayCell.label.contains("기록 있음") {
            // 이전 실행이 남긴 기록이 있으면 먼저 지운다 (테스트 기록만 있는 시뮬레이터)
            deleteCut(in: todayCell)
        }
        let startCount = cutCount()

        element("home.addCutButton").tap()
        let library = element("addCut.pickFromLibrary")
        XCTAssertTrue(library.waitForExistence(timeout: 15), "기록 추가 화면이 열리지 않았어요", file: file, line: line)
        element("addCut.category.gym").tap()
        library.tap()
        pickFirstPhoto(file: file, line: line)
        shot("add-cut-picked")
        if adjustsFraming { adjustFraming(file: file, line: line) }
        element("addCut.next").tap()

        XCTAssertTrue(element("stamp.canvas").waitForExistence(timeout: 15), "스탬프 편집 화면이 열리지 않았어요", file: file, line: line)
        return (todayCell, startCount)
    }

    /// 1.5 구도 맞추기: 고른 사진 · 영상 미리보기를 핀치로 키우면 [초기화] 가 보이고, 누르면 기본 구도로 돌아간다.
    /// 다시 키워 둔 채로 돌아간다 ([다음] 에서 맞춘 구도로 굽는다).
    private func adjustFraming(file: StaticString = #filePath, line: UInt = #line) {
        let canvas = element("addCut.canvas")
        let reset = element("addCut.framingReset")
        XCTAssertTrue(element("addCut.framingHint").waitForExistence(timeout: 15), "구도 맞추기 안내가 없어요", file: file, line: line)
        XCTAssertTrue(waitFor { (canvas.value as? String) == "기본 구도" }, "고른 직후 구도가 기본이 아니에요: \(canvas.value as? String ?? "")", file: file, line: line)
        XCTAssertFalse(reset.exists, "확대 · 이동 전에 초기화 버튼이 보여요", file: file, line: line)

        canvas.pinch(withScale: 2.0, velocity: 1.5)
        XCTAssertTrue(waitFor { (canvas.value as? String ?? "").contains("확대") }, "핀치로 미리보기가 커지지 않았어요: \(canvas.value as? String ?? "")", file: file, line: line)
        XCTAssertTrue(reset.waitForExistence(timeout: 15), "확대했는데 초기화 버튼이 없어요", file: file, line: line)
        shot("add-cut-framed")
        reset.tap()
        XCTAssertTrue(waitFor { (canvas.value as? String) == "기본 구도" }, "초기화를 눌러도 기본 구도로 돌아가지 않았어요: \(canvas.value as? String ?? "")", file: file, line: line)
        XCTAssertTrue(waitFor { !reset.exists }, "기본 구도인데 초기화 버튼이 남아 있어요", file: file, line: line)

        // 다시 키우고 끌어 옮겨 둔다
        canvas.pinch(withScale: 1.6, velocity: 1.5)
        XCTAssertTrue(waitFor { (canvas.value as? String ?? "").contains("확대") }, "두 번째 핀치가 먹지 않았어요", file: file, line: line)
        canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: canvas.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.6)))
        XCTAssertTrue(reset.waitForExistence(timeout: 15), "다시 키웠는데 초기화 버튼이 없어요", file: file, line: line)
        shot("add-cut-framed-again")
    }

    /// 시스템 사진 고르기에서 첫 사진(또는 영상)을 누르고 [다음] 이 켜질 때까지 기다린다.
    /// - 사진 고르기는 다른 프로세스에서 그려져 사진 칸이 접근성 요소로 안 보일 수 있다 → 그때는 화면 위치로 누른다.
    /// - 느린 Intel 시뮬레이터에서는 사진 고르기가 막 떴을 때 누른 것이 빠질 수 있다(2026-12-31 main run 52941317823:
    ///   60초 뒤에도 사진 고르기가 그대로 떠 있었다). 60초 안에 [다음] 이 켜지지 않았을 때
    ///   사진 고르기가 아직 보이면 한 번 더 누르고, 닫혔으면(사진은 골랐고 반영만 늦음) 60초 더 기다린다.
    private func pickFirstPhoto(file: StaticString = #filePath, line: UInt = #line) {
        let next = app.buttons["addCut.next"]
        for attempt in 1...2 {
            var asset: XCUIElement?
            _ = waitFor(timeout: 30) {
                asset = firstPickerAsset()
                return asset != nil
            }
            if attempt == 1 { shot("photo-picker") }
            if let asset {
                asset.tap()
            } else {
                print("[uitest] picker cells not exposed; tapping the first grid column by position")
                // 첫 줄 · 둘째 줄 첫 칸 어디든 사진이다 (안내 배너가 있으면 첫 줄, 없으면 둘째 줄)
                app.coordinate(withNormalizedOffset: CGVector(dx: 0.165, dy: 0.43)).tap()
            }
            if waitFor(timeout: 60, { next.exists && next.isEnabled }) { return }
            let stillPicking = firstPickerAsset() != nil
            print("[uitest] pick attempt \(attempt): [다음] still off, picker visible=\(stillPicking)")
            if !stillPicking {
                if waitFor(timeout: 60, { next.exists && next.isEnabled }) { return }
                break
            }
            shot("photo-picker-retry")
        }
        XCTAssertTrue(next.exists && next.isEnabled, "사진을 골라도 [다음] 버튼이 켜지지 않았어요", file: file, line: line)
    }

    /// 새 컷 스탬프 편집 시작 상태: 스탬프 없이(선택 없음) 시작한다 (1.2 — 기본 날짜 스탬프 없음).
    /// 고르기 칸 아래 한 줄 메모 · Apple 건강 버튼은 보이기만 확인한다 (시뮬레이터에서는 HealthKit 을 검증하지 않는다).
    private func assertNewCutStartsEmpty(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element("stamp.emptyHint").waitForExistence(timeout: 15), "새 컷인데 빈 안내가 없어요", file: file, line: line)
        XCTAssertFalse(element("stamp.item.0").exists, "새 컷에 스탬프가 미리 붙어 있어요", file: file, line: line)
        XCTAssertFalse(element("stamp.frame").exists, "새 컷에 프레임이 미리 얹혀 있어요", file: file, line: line)
        XCTAssertTrue(element("stamp.watermark").exists, "편집 화면에 DAYCUT 워터마크가 없어요", file: file, line: line)
        XCTAssertTrue(element("stamp.memo").waitForExistence(timeout: 15), "스탬프 화면에 한 줄 메모 카드가 없어요", file: file, line: line)
        XCTAssertTrue(element("stamp.healthImport").exists, "스탬프 화면에 Apple 건강에서 운동 불러오기 버튼이 없어요", file: file, line: line)
        XCTAssertFalse(element("stamp.healthMetrics").exists, "불러오지 않은 운동 데이터가 스탬프 화면에 보여요", file: file, line: line)
    }

    // MARK: - 설정 (오늘의 컷 알림)

    func testGSettingsReminder() throws {
        app.launch()
        let settings = element("home.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: 30), "홈에 설정 버튼이 없어요")
        settings.tap()
        let toggle = element("settings.reminderToggle")
        XCTAssertTrue(toggle.waitForExistence(timeout: 15), "설정 시트가 열리지 않았어요")
        // 기본은 꺼짐 · 20:00, 켜기 전에는 권한을 묻지 않는다
        XCTAssertEqual(toggle.value as? String, "0", "오늘의 컷 알림이 기본으로 켜져 있어요")
        XCTAssertTrue(element("settings.reminderTime").exists, "알림 시각 선택이 없어요")
        XCTAssertFalse(app.alerts.firstMatch.exists, "켜지도 않았는데 알림 권한을 물어요")
        shot("settings")

        // 켜면 권한을 묻는다 → [허용 안 함] 이면 꺼진 채로 돌아오고 설정 앱 안내가 보인다
        // SwiftUI 토글은 글자 쪽을 눌러도 바뀌지 않을 수 있어 스위치(오른쪽 끝)를 누른다
        let innerSwitch = toggle.switches.firstMatch
        // 시트가 올라오는 중에 누르면 빗나가 권한도 묻지 않는다 (느린 러너 · 재시도 없음, 2027-01-02 PR #41 G :659 —
        // 실패 화면: 스위치 꺼짐 · 권한 창 없음) → 누를 수 있고 자리가 두 번 연달아 같을 때(시트가 멈춤)까지 기다린다
        let switchTarget = innerSwitch.exists ? innerSwitch : toggle
        var lastFrame = CGRect.null
        XCTAssertTrue(waitFor {
            let frame = switchTarget.frame
            defer { lastFrame = frame }
            return switchTarget.isHittable && frame == lastFrame
        }, "알림 스위치가 멈추지 않아 누를 수 없어요")
        if innerSwitch.exists {
            innerSwitch.tap()
        } else {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deny = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["허용 안 함", "Don’t Allow", "Don't Allow"])).firstMatch
        if deny.waitForExistence(timeout: 20) {
            shot("settings-permission")
            deny.tap()
        }
        XCTAssertTrue(element("settings.deniedNotice").waitForExistence(timeout: 20), "권한을 거부했는데 안내가 없어요")
        XCTAssertTrue(waitFor { (toggle.value as? String) == "0" }, "권한을 거부했는데 알림이 켜져 있어요")
        XCTAssertTrue(element("settings.openSystemSettings").exists, "설정 열기 버튼이 없어요")
        shot("settings-denied")
        element("settings.done").tap()
        XCTAssertTrue(waitFor { !toggle.exists }, "설정 시트가 닫히지 않았어요")
    }

    // MARK: - 설정 (자동 리캡, 1.3)

    func testHSettingsAutoRecap() throws {
        app.launch()
        let settings = element("home.settings")
        XCTAssertTrue(settings.waitForExistence(timeout: 30), "홈에 설정 버튼이 없어요")
        settings.tap()
        let toggle = element("settings.autoRecapToggle")
        XCTAssertTrue(toggle.waitForExistence(timeout: 15), "설정에 자동 리캡이 없어요")
        // 기본은 꺼짐: 주기 고르기는 숨어 있고, 켜기 전에는 권한을 묻지 않는다
        XCTAssertEqual(toggle.value as? String, "0", "자동 리캡이 기본으로 켜져 있어요")
        XCTAssertFalse(element("settings.autoRecapCadence.weekly").exists, "꺼져 있는데 주기 고르기가 보여요")
        XCTAssertFalse(app.alerts.firstMatch.exists, "켜지도 않았는데 알림 권한을 물어요")
        XCTAssertTrue(element("settings.reminderToggle").exists, "오늘의 컷 알림이 사라졌어요")
        shot("auto-recap-off")

        // 켜면 알림 권한을 묻는다 (테스트 G 에서 이미 거부했으면 묻지 않고 바로 안내) → [허용 안 함] 이면 꺼진 채로 안내
        let innerSwitch = toggle.switches.firstMatch
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deny = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["허용 안 함", "Don’t Allow", "Don't Allow"])).firstMatch
        let deniedNotice = element("settings.autoRecapDeniedNotice")
        // 느린 러너에서는 시트가 막 뜬 직후 누른 것이 빠질 수 있다(2027-01-01 PR #34 H: 권한 묻기도 안내도 없이 꺼진 그대로) →
        // 권한 묻기 · 안내가 모두 없고 토글도 꺼져 있으면 한 번만 다시 누른다
        for attempt in 1...2 {
            if innerSwitch.exists {
                innerSwitch.tap()
            } else {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
            }
            if deny.waitForExistence(timeout: 15) {
                deny.tap()
            }
            if deniedNotice.waitForExistence(timeout: 20) { break }
            guard attempt == 1, (toggle.value as? String) == "0", !deny.exists else { break }
            print("[uitest] auto recap toggle tap missed; tapping once more")
        }
        XCTAssertTrue(deniedNotice.exists, "권한을 거부했는데 자동 리캡 안내가 없어요")
        XCTAssertTrue(waitFor { (toggle.value as? String) == "0" }, "권한을 거부했는데 자동 리캡이 켜져 있어요")
        XCTAssertFalse(element("settings.autoRecapCadence.weekly").exists, "꺼져 있는데 주기 고르기가 보여요")
        shot("auto-recap-denied")
        element("settings.done").tap()
        XCTAssertTrue(waitFor { !toggle.exists }, "설정 시트가 닫히지 않았어요")

        // 주간 리캡 화면 (캡처용 실행 인자 -openWeeklyRecap): 기간 제목 · 월간과 같은 옵션 · 만들기 버튼. 영상은 만들지 않는다.
        app.terminate()
        app.launchArguments = Self.koreanArguments + ["-openWeeklyRecap", "YES"]
        app.launch()
        XCTAssertTrue(element("recap.period").waitForExistence(timeout: 30), "주간 리캡 화면이 열리지 않았어요")
        XCTAssertFalse(element("recap.month").exists, "주간 리캡인데 월 제목이 보여요")
        XCTAssertTrue(element("recap.make").exists, "주간 리캡에 영상 만들기 버튼이 없어요")
        XCTAssertTrue(element("recap.includeIntro").exists && element("recap.showStamps").exists, "주간 리캡에 옵션이 없어요")
        shot("weekly-recap")
        element("recap.close").tap()
        XCTAssertTrue(waitFor { !self.element("recap.close").exists }, "주간 리캡 화면이 닫히지 않았어요")
    }

    // MARK: - 앱 테마

    func testDThemeChangesAndPersists() throws {
        app.launch()
        let themeButton = element("home.theme")
        XCTAssertTrue(themeButton.waitForExistence(timeout: 30), "홈에 테마 버튼이 없어요")
        themeButton.tap()
        XCTAssertTrue(element("theme.preview").waitForExistence(timeout: 15), "테마 시트가 열리지 않았어요")
        XCTAssertTrue(element("theme.custom").exists, "직접 고르기(ColorPicker)가 없어요")
        for accent in ["lime", "coral", "sky", "lavender", "orange"] {
            XCTAssertTrue(element("theme.accent.\(accent)").exists, "포인트 색 \(accent) 가 없어요")
        }

        let light = element("theme.mode.light")
        light.tap()
        XCTAssertTrue(waitFor { light.isSelected }, "라이트 모드가 선택되지 않았어요")
        let coral = element("theme.accent.coral")
        coral.tap()
        XCTAssertTrue(waitFor { coral.isSelected }, "코랄 핑크가 선택되지 않았어요")
        shot("theme-sheet")

        element("theme.done").tap()
        XCTAssertTrue(waitFor { !self.element("theme.preview").exists }, "테마 시트가 닫히지 않았어요")
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 15), "홈으로 돌아오지 않았어요")
        shot("home-themed")

        // 앱을 껐다 켜도 고른 테마가 남아 있다
        app.terminate()
        app.launch()
        XCTAssertTrue(themeButton.waitForExistence(timeout: 30), "다시 켠 뒤 테마 버튼이 없어요")
        shot("home-themed-relaunch")
        themeButton.tap()
        XCTAssertTrue(element("theme.preview").waitForExistence(timeout: 15), "테마 시트가 다시 열리지 않았어요")
        XCTAssertTrue(waitFor { light.isSelected && coral.isSelected }, "다시 켜니 테마(라이트 · 코랄)가 풀렸어요")

        // 기본(다크 · 네온 라임)으로 되돌려 다른 테스트 · 캡처에 영향을 주지 않는다
        element("theme.reset").tap()
        XCTAssertTrue(waitFor { self.element("theme.mode.dark").isSelected && self.element("theme.accent.lime").isSelected }, "기본 테마로 돌아가지 않았어요")
        shot("theme-reset")
        element("theme.done").tap()
        XCTAssertTrue(waitFor { !self.element("theme.preview").exists }, "테마 시트가 닫히지 않았어요")
    }

    // MARK: - 앱 아이콘

    /// 시뮬레이터 홈 화면(springboard)에 DAYCUT 아이콘이 보이는지 확인하고 캡처한다
    func testEAppIconOnHomeScreen() throws {
        app.launch()
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 30), "앱이 켜지지 않았어요")
        XCUIDevice.shared.press(.home)

        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons["DAYCUT"]
        XCTAssertTrue(icon.waitForExistence(timeout: 30), "홈 화면에 DAYCUT 아이콘이 없어요")
        // 새로 설치한 앱은 뒤쪽 페이지에 있을 수 있다 → 페이지마다 잠깐 기다렸다가(홈으로 가는 움직임이 끝나야 누를 수 있다) 옆으로 넘긴다.
        // 맨 끝(앱 보관함)까지 넘어가면 첫 페이지로 돌아와 한 번 더 찾는다 (2027-01-01 PR #34 E: 0.8초만 보고 넘겨 앱 보관함에서 끝남)
        func hittableSoon(_ seconds: Double) -> Bool {
            let end = Date().addingTimeInterval(seconds)
            repeat {
                // 움직이는 중에는 아이콘 자리가 비어 isHittable 이 오류로 남는다(PR #43: "Activation point invalid")
                // → 화면 안에 자리가 잡혔을 때만 묻는다
                let frame = icon.exists ? icon.frame : .zero
                if !frame.isEmpty, springboard.frame.contains(CGPoint(x: frame.midX, y: frame.midY)), icon.isHittable {
                    return true
                }
                usleep(500_000)
            } while Date() < end
            return false
        }
        var found = hittableSoon(8)
        for round in 0..<2 where !found {
            if round == 1 {
                // 홈 버튼 → 첫 페이지 (앱 보관함에서도 돌아온다). 그래도 뒤쪽이면 오른쪽으로 넘겨 맨 앞까지
                XCUIDevice.shared.press(.home)
                usleep(1_500_000)
                for _ in 0..<6 { springboard.swipeRight(); usleep(600_000) }
                found = hittableSoon(5)
            }
            var pages = 0
            while !found && pages < 5 {
                springboard.swipeLeft()
                pages += 1
                found = hittableSoon(4)
            }
        }
        XCTAssertTrue(found, "DAYCUT 아이콘이 화면에 보이지 않아요")
        shot("springboard")
    }

    // MARK: - 영어

    /// 시스템 언어가 English 면 화면 · 날짜가 영어로 나오고, 앱 안 언어 설정(한국어)이 시스템보다 앞서며 재시작해도 남는다
    func testFEnglishLanguageSmoke() throws {
        app.launchArguments = Self.englishArguments
        app.launch()
        let add = element("home.addCutButton")
        XCTAssertTrue(add.waitForExistence(timeout: 30), "앱이 켜지지 않았어요")
        // 이전 실행이 앱 안 언어를 남겨 두었으면 시스템으로 되돌리고 시작한다
        if !add.label.contains("Add today's cut") {
            setAppLanguage("system")
        }
        XCTAssertTrue(waitForLabelContaining(add, "Add today's cut", timeout: 15), "영어 홈이 아니에요: \(add.label)")
        XCTAssertTrue(element("home.theme").label == "Change theme", "테마 버튼 접근성 이름이 영어가 아니에요: \(element("home.theme").label)")
        XCTAssertTrue(waitForLabelContaining(element("home.monthTitle"), Self.monthTitle(offset: 0), timeout: 15), "연/월 제목(숫자)이 바뀌었어요")

        // 캘린더 날짜도 영어: "December 25, Today, …"
        let todayCell = element("calendar.day.\(Self.todayKey())")
        XCTAssertTrue(todayCell.waitForExistence(timeout: 15), "캘린더에 오늘 칸이 없어요")
        let english = DateFormatter()
        english.locale = Locale(identifier: "en_US")
        english.setLocalizedDateFormatFromTemplate("MMMMd")
        let todayText = english.string(from: Date())
        XCTAssertTrue(todayCell.label.contains(todayText) && todayCell.label.contains("Today"), "오늘 칸 이름이 영어 날짜가 아니에요: \(todayCell.label)")
        shot("en-home")

        // 기록 추가 화면 (영어)
        add.tap()
        let pick = element("addCut.pickFromLibrary")
        XCTAssertTrue(pick.waitForExistence(timeout: 15), "기록 추가 화면이 열리지 않았어요")
        XCTAssertTrue(waitForLabelContaining(pick, "Choose from Photos", timeout: 15), "사진 고르기 버튼이 영어가 아니에요: \(pick.label)")
        XCTAssertTrue(element("addCut.next").label.contains("Next: Stamps"), "다음 버튼이 영어가 아니에요: \(element("addCut.next").label)")
        shot("en-add-cut")
        element("addCut.close").tap()
        XCTAssertTrue(waitFor { add.exists && add.isHittable }, "홈으로 돌아오지 않았어요")

        // 테마 · 언어 시트: 시스템 따라가기 · 한국어 · English
        element("home.theme").tap()
        XCTAssertTrue(element("theme.preview").waitForExistence(timeout: 15), "테마 시트가 열리지 않았어요")
        for language in ["system", "ko", "en"] {
            XCTAssertTrue(element("theme.language.\(language)").exists, "언어 \(language) 선택지가 없어요")
        }
        XCTAssertTrue(element("theme.language.system").isSelected, "기본 언어가 '시스템 따라가기'가 아니에요")
        XCTAssertTrue(element("theme.language.system").label.contains("Use system"), "시스템 따라가기가 영어가 아니에요: \(element("theme.language.system").label)")
        element("theme.language.ko").tap()
        XCTAssertTrue(waitForLabelContaining(element("theme.language.hint"), "applies when you close", timeout: 15), "닫으면 바뀐다는 안내가 없어요: \(element("theme.language.hint").label)")
        shot("en-theme")
        element("theme.done").tap()
        XCTAssertTrue(waitForLabelContaining(add, "오늘의 컷 남기기", timeout: 20), "한국어로 바뀌지 않았어요: \(add.label)")
        XCTAssertTrue(element("home.theme").label == "테마 바꾸기", "테마 버튼이 한국어가 아니에요: \(element("home.theme").label)")
        shot("en-home-korean")

        // 시스템은 영어 그대로여도 앱 안 설정(한국어)이 남는다
        app.terminate()
        app.launch()
        XCTAssertTrue(waitForLabelContaining(add, "오늘의 컷 남기기", timeout: 30), "다시 켜니 한국어 설정이 풀렸어요: \(add.label)")
        shot("en-home-korean-relaunch")

        // 시스템 따라가기로 되돌려 다른 테스트 · 캡처에 영향을 주지 않는다
        setAppLanguage("system")
        XCTAssertTrue(waitForLabelContaining(add, "Add today's cut", timeout: 20), "시스템(영어)으로 돌아가지 않았어요: \(add.label)")
        shot("en-home-system")
    }

    /// 테마 · 언어 시트에서 언어를 고르고 닫는다 (닫을 때 적용)
    private func setAppLanguage(_ rawValue: String) {
        element("home.theme").tap()
        XCTAssertTrue(element("theme.preview").waitForExistence(timeout: 15), "테마 시트가 열리지 않았어요")
        element("theme.language.\(rawValue)").tap()
        XCTAssertTrue(waitFor { self.element("theme.language.\(rawValue)").isSelected }, "언어 \(rawValue) 가 선택되지 않았어요")
        element("theme.done").tap()
        XCTAssertTrue(waitFor { !self.element("theme.preview").exists }, "테마 시트가 닫히지 않았어요")
        XCTAssertTrue(element("home.addCutButton").waitForExistence(timeout: 20), "홈으로 돌아오지 않았어요")
    }

    // MARK: - 도우미

    private func deleteCut(in cell: XCUIElement) {
        cell.tap()
        XCTAssertTrue(element("detail.date").waitForExistence(timeout: 15), "상세 화면이 열리지 않았어요")
        deleteFromDetail()
        XCTAssertTrue(waitForLabelContaining(cell, "기록 없음", timeout: 15), "남아 있던 기록을 지우지 못했어요")
    }

    /// 스탬프 편집 아래 고르기 칸(스크롤)의 버튼을 누른다.
    /// 버튼이 그 칸 안에서 누를 수 있을 때까지 고르기 칸만 위아래로 끈다 (캔버스를 건드리면 스탬프가 움직인다).
    /// 가로 스크롤(날짜 타일 · 붙인 스탬프 층 칩) 위에서 끌면 세로 스크롤로 전달되지 않으므로
    /// 손가락을 내용 왼쪽 여백(패딩 16pt 바깥, x ≈ 8pt)에서 천천히 끈다.
    /// 관성(빠른 끌기)이 지나치지 않게 방향과 거리를 매번 다시 재고, 멀면 길게 · 가까우면 짧게 끈다.
    /// 버튼이 칸 경계에 몇 pt 걸쳐 있어도 가운데가 칸 안에 들어오고 누를 수 있으면 통과로 본다.
    private func tapControl(_ target: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(target.waitForExistence(timeout: 15), "버튼이 없어요: \(target.identifier)", file: file, line: line)
        let controls = app.scrollViews["stamp.controls"].firstMatch
        if controls.exists {
            // 고르기 칸 중 실제로 보이는 부분: 칸은 아래 [저장] · [9:16 바로 저장/공유] 막대 밑까지 이어지므로 막대 위까지만 본다.
            // (막대 밑에 가린 버튼을 누르면 [저장] 이 눌려 컷이 저장된다 — 2027-01-01 PR #34 C1 · C3: 첫 화면의 둘째 탭 줄이 막대 밑)
            let saveBar = app.buttons["stamp.save"].firstMatch
            func visibleBox() -> CGRect {
                var box = controls.frame
                if saveBar.exists {
                    let barTop = saveBar.frame.minY - 4
                    if barTop > box.minY, barTop < box.maxY { box.size.height = barTop - box.minY }
                }
                return box
            }
            // 누를 수 있고 버튼 전체(위아래)가 고르기 칸의 보이는 부분([저장] 막대 위) 안에 있으면 보이는 것으로 본다.
            // 칸보다 큰 버튼만 가운데가 안에 있으면 된다
            func isReachable() -> Bool {
                let box = visibleBox()
                let frame = target.frame
                guard target.isHittable, frame.midX >= box.minX, frame.midX <= box.maxX else { return false }
                if frame.height >= box.height { return frame.midY >= box.minY && frame.midY <= box.maxY }
                return frame.minY >= box.minY && frame.maxY <= box.maxY
            }
            // 끌기가 버튼 누르기로 잘못 쓰이면 스탬프가 붙는다 (2027-01-01 PR #35 첫 CI C1: 다시 연 편집기에서 종목 스티커가
            // 왼쪽 첫 칸부터 차례로 20개까지 붙음) → 끌기는 짧게 눌러 시작한다. 왼쪽 끝은 화면 가장자리 뒤로가기 제스처 자리라
            // 끌어도 스크롤이 안 될 때가 있어(PR #35 네 번째 CI C1 1회차: 25번 끌어도 그대로) 오른쪽 여백(끝에서 6pt)에서 끈다.
            // 끌 때마다 스탬프 수를 읽는 확인은 느린 러너에서 화면 조회가 두 번씩 늘어 뺐다 — C1 의 스탬프 개수 확인이 잡는다
            var scrolled = false
            for _ in 0..<25 {
                if isReachable() { break }
                scrolled = true
                let box = visibleBox()
                let frame = target.frame
                let below = frame.midY > box.midY
                let distance = below ? frame.maxY - box.maxY : box.minY - frame.minY
                // 크게 한 번에 끌거나, 가까우면 짧게 끌어 칸 안에 맞춘다
                // 짧게 끌면(칸의 10% ≈ 22pt) 느린 러너에서 스크롤로 잡히지 않아 제자리일 때가 있다(PR #35 다섯 번째 CI C1 :200) →
                // 가까워도 칸의 30%(≈ 68pt) 는 끈다. 대상(48pt 이하)이 들어갈 여유(칸 높이 - 대상)가 그보다 커서 넘쳐도 되돌아와 맞는다
                let span: CGFloat = distance > box.height * 0.5 ? 0.6 : 0.3
                // 끄는 자리도 보이는 부분 안에서 고른다 (막대 위에서 끌기 시작하지 않게).
                // 가로는 오른쪽 끝에서 6pt — 내용 여백(16pt) 안쪽이라 버튼 · 타일 위가 아니다
                let origin = controls.coordinate(withNormalizedOffset: .zero)
                let left: CGFloat = max(0, box.maxX - controls.frame.minX - 6)
                let top = box.minY - controls.frame.minY
                let startY = top + box.height * (below ? 0.85 : 0.15)
                let endY = top + box.height * (below ? 0.85 - span : 0.15 + span)
                let start = origin.withOffset(CGVector(dx: left, dy: startY))
                let end = origin.withOffset(CGVector(dx: left, dy: endY))
                // 오래 누른 채 시작하지 않는다 (누르기로 읽히지 않게)
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.1)
                usleep(600_000)
            }
            XCTAssertTrue(isReachable(),
                          "고르기 칸에서 버튼을 보이게 하지 못했어요: \(target.identifier) \(target.frame) / \(visibleBox()) hittable=\(target.isHittable)",
                          file: file, line: line)
            // 끈 뒤 아직 미끄러지는 중에 누르면 탭이 스크롤 멈춤으로만 쓰인다 → 자리가 멈출 때까지 기다린다
            if scrolled {
                var last = target.frame
                for _ in 0..<10 {
                    usleep(400_000)
                    let now = target.frame
                    if abs(now.minY - last.minY) < 0.5 { break }
                    last = now
                }
            }
        }
        target.tap()
    }

    /// 글자 칸을 눌러 키보드 입력을 받을 때까지 맞춘다.
    /// 누른 직후에는 키보드가 올라오며 편집기가 화면을 다시 배치한다(미리보기 축소 · 아래 버튼 숨김 · 메모 카드 올리기).
    /// 그동안 앱 화면 스레드가 바쁠 때 조회(`hasKeyboardFocus` 등)를 하면 XCTest 가 최대 30초 기다리다 실패로 기록하므로,
    /// 누른 뒤 잠시 앱에 묻지 않고 기다렸다가 키보드 → 커서 순서로 한 번씩만 확인한다. 커서가 없으면 다시 누른다 (최대 3번).
    /// `inStampControls` 가 false 면(시트 안 칸) 고르기 칸 스크롤 없이 바로 누른다.
    private func focusTextField(_ field: XCUIElement, inStampControls: Bool = true, file: StaticString = #filePath, line: UInt = #line) {
        func hasFocus() -> Bool { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }
        let keyboard = app.keyboards.firstMatch
        for attempt in 1...3 {
            if inStampControls {
                tapControl(field, file: file, line: line)
            } else if attempt > 1 {
                // 시트 안 칸은 시트가 스스로 커서를 넣는다 → 첫 번에는 누르지 않고, 빠졌을 때만 누른다
                field.tap()
            }
            // 키보드 애니메이션 · 다시 배치가 끝날 때까지 조회하지 않는다
            sleep(2)
            if keyboard.waitForExistence(timeout: 20), hasFocus() {
                return
            }
            print("[uitest] focus attempt \(attempt) missed: \(field.identifier)")
        }
        XCTFail("글자 칸에 입력 커서가 들어가지 않았어요: \(field.identifier)", file: file, line: line)
    }

    /// 1.4: 삭제는 상세 오른쪽 위 `···` 메뉴(`detail.more`) 안에 있다 → 메뉴를 열고 [삭제] → 확인 창 [삭제]
    private func deleteFromDetail() {
        let more = element("detail.more")
        XCTAssertTrue(waitFor { more.exists && more.isHittable }, "상세 화면의 더 보기(···) 버튼이 없어요")
        more.tap()
        var delete = element("detail.delete")
        if !waitFor({ delete.exists && delete.isHittable }) {
            // 메뉴 항목은 식별자 대신 이름으로만 잡히기도 한다
            delete = app.buttons["삭제"].firstMatch
        }
        XCTAssertTrue(delete.waitForExistence(timeout: 15), "더 보기 메뉴에 삭제가 없어요")
        delete.tap()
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

    private static func todayKey(_ date: Date = Date()) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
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

    /// 캔버스 스탬프 값("가로 21% · 세로 82% · …")에서 가로 · 세로 % 를 읽는다
    private static func percents(_ value: String) -> (x: Int, y: Int)? {
        let numbers = value.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        guard numbers.count >= 2 else { return nil }
        return (numbers[0], numbers[1])
    }

    /// 입력 커서가 들어간 칸에 글자를 쓰고, 칸 값에 `expect` 가 들어갈 때까지 기다린다.
    /// 느린 시뮬레이터에서는 커서 · 키보드가 떠 있는데도 `typeText` 가 통째로 빠질 때가 있다(2026-12-31 PR #33 C 1회차,
    /// `uitest/C-20-zz-fail.png`). 그때(칸 값이 쓰기 전과 같으면)만 칸을 다시 눌러 한 번 더 쓴다 — 일부라도 써졌으면 다시 쓰지 않는다(두 번 쓰이지 않게).
    /// 글자를 쓰고 `expect` 가 칸에 들어갔는지 본다. 느린 러너에서 한글 입력이 통째로 빠지거나
    /// 일부만 들어가면(예: "스탬프 메모" → "스", main run 53101384284) 한 번만 지우고 다시 쓴다.
    /// (테스트가 쓰는 칸은 모두 빈 칸에서 시작한다.)
    private func typeText(_ text: String, into field: XCUIElement, expect: String) -> Bool {
        let before = field.value as? String ?? ""
        field.typeText(text)
        if waitFor(timeout: 15, { (field.value as? String ?? "").contains(expect) }) { return true }
        let now = field.value as? String ?? ""
        if (field.value(forKey: "hasKeyboardFocus") as? Bool) != true { field.tap() }
        sleep(1)
        if now == before {
            print("[uitest] typeText dropped in \(field.identifier); typing once more")
        } else {
            print("[uitest] typeText partial in \(field.identifier): \(now); clearing and typing once more")
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: now.count + 2))
            sleep(1)
        }
        field.typeText(text)
        return waitFor(timeout: 15) { (field.value as? String ?? "").contains(expect) }
    }

    /// 월간 영상이 다 만들어질 때까지 기다린다. 결과: 완성했는지 · 실패 이유(알림 문구 · 시간 초과 상태).
    /// - 영상을 만드는 동안은 앱이 바빠 화면 읽기 한 번이 오래 걸린다 → 화면 전체(`descendants(.any)`)를 0.5초마다 훑지 않고,
    ///   정해진 버튼 · 요소(`app.buttons[…]` 등)만 5초마다 본다 (PR #20 방식, 화면 읽기 부하를 줄인다).
    /// - 세 상태를 함께 본다: 완성(`recap.saveToPhotos` 버튼) · 진행 중(`recap.progress` / `recap.cancel`) · 오류 알림.
    ///   진행 표시는 합성이 끝나거나 알림이 뜨면 곧 사라지므로 있는지(`exists`)만 보고 라벨 · 값은 읽지 않는다
    ///   (사라지는 순간 읽으면 그 조회가 "No matches found" 실패로 남는다 — 2026-12-31 main run 52941317823).
    /// - 오류 알림이 뜨면 끝까지 기다리지 않고 그 문구를 돌려준다. 못 만들면 그때 화면을 `recap-making` 으로 남긴다.
    /// - 기다리는 동안만 `continueAfterFailure` 를 켜 두어, 화면 읽기 시간 초과가 나도 화면을 남긴 뒤 실패로 끝낸다.
    private func waitForRecapVideo(timeout: TimeInterval) -> (done: Bool, detail: String) {
        let save = app.buttons["recap.saveToPhotos"]
        let progress = app.otherElements["recap.progress"]
        let cancel = app.buttons["recap.cancel"]
        let make = app.buttons["recap.make"]
        let alert = app.alerts.firstMatch
        let started = Date()
        let failuresBefore = testRun?.totalFailureCount ?? 0
        let previous = continueAfterFailure
        continueAfterFailure = true
        defer { continueAfterFailure = previous }

        func elapsed() -> Int { Int(Date().timeIntervalSince(started)) }
        func failed() -> Bool { (testRun?.totalFailureCount ?? 0) > failuresBefore }
        var lastLog = -15
        var detail = ""
        while true {
            if save.exists {
                print("[uitest] recap 영상 완성 \(elapsed())초")
                return (!failed(), "\(elapsed())초")
            }
            if alert.exists {
                var texts: [String] = []
                for text in [alert.label] + alert.staticTexts.allElementsBoundByIndex.map(\.label) where !text.isEmpty && !texts.contains(text) {
                    texts.append(text)
                }
                detail = "오류 알림 \(elapsed())초: \(texts.joined(separator: " / "))"
                break
            }
            if failed() {
                detail = "화면 읽기 실패 \(elapsed())초"
                break
            }
            if elapsed() - lastLog >= 15 {
                lastLog = elapsed()
                print("[uitest] recap 기다리는 중 \(elapsed())초: 진행 표시 \(progress.exists || cancel.exists) · 만들기 버튼 \(make.exists)")
            }
            if elapsed() >= Int(timeout) {
                // 시간 초과 직전에 끝났을 수 있다
                if save.exists { return (!failed(), "\(elapsed())초") }
                detail = "\(Int(timeout))초 시간 초과 · 진행 표시 \(progress.exists || cancel.exists) · 만들기 버튼 \(make.exists)"
                break
            }
            sleep(5)
        }
        print("[uitest] recap 영상을 만들지 못했어요: \(detail)")
        shot("recap-making")
        return (false, detail)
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

    /// "-[DaycutUITests testAEmptyHome…]" → "A", "-[DaycutUITests testC2StampEditorTour]" → "C2"
    /// (C1 · C2 · C3 캡처 이름이 서로 덮어쓰지 않게 알파벳 뒤 숫자까지)
    private static func testPrefix(for name: String) -> String {
        guard let range = name.range(of: " test") else { return "X" }
        let rest = name[range.upperBound...]
        guard let first = rest.first else { return "X" }
        return String(first) + String(rest.dropFirst().prefix(while: \.isNumber))
    }

    override func tearDownWithError() throws {
        // 실패한 순간의 화면을 남긴다
        if let run = testRun, run.failureCount > 0 {
            shot("zz-fail")
        }
    }
}
