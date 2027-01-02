# CLAUDE.md — DAYCUT (데이컷)

> 기획 · 화면 · 기술 방침의 원본은 `docs/DAYCUT-개발지침.md` (MVP 1.0). 이 파일은 그 지침을 코드로 옮길 때의 작업 규칙이다.

## 프로젝트 개요
- 앱 이름: **DAYCUT** (데이컷) · 슬로건 `RECORD DAILY. RELIVE MONTHLY.`
- 매일 운동한 순간을 사진 1장 또는 1~3초 영상으로 남기고, 한 달 기록을 9:16 숏폼 영상으로 만드는 iOS 네이티브 앱 (SwiftUI)
- 최소 지원: iOS 17 (Observation, PhotosUI, AVFoundation)
- 번들 ID: `com.hanwool.daycut`
- 저장: 회원가입 · 서버 없이 기기 안 `Documents/cuts/` 에 저장한다.
  - `index.json` = 모든 컷의 메타데이터 (`JSONCutRepository`), 미디어 = `cuts/yyyy-MM/<id>.jpg|mp4`, 썸네일 = `<id>-thumb.jpg`
  - 사진첩 원본을 지워도 기록이 깨지지 않도록 앱 폴더에 복사본을 둔다.
  - `WorkoutCut` · `CutMedia` · `StampSelection` 의 속성 이름 · 타입, `WorkoutCategory` rawValue, `StampPreset.id` 는 저장 파일에 들어간다. 바꾸기 전에 기존 파일을 읽는 방법(`formatVersion`)을 먼저 정한다.
  - 컷의 스탬프는 `stamps` 배열(순서 = 레이어, 뒤가 위)이다. 예전 파일의 단일 `stamp` 키는 읽을 때 1개짜리 배열로 바꾸고(`WorkoutCut.init(from:)`), 쓸 때는 `stamps` 만 쓴다. `StampSelection` 의 `x` · `y`(0~1 비율 중심) · `scale` · `rotation`(라디안) 이 없으면 예전 모서리(`position`) 자리 · 배율 1 · 회전 0 으로 그린다.
  - 스탬프 색: `tone`(white · black rawValue 그대로)은 남기고, 그 밖의 색(8색 칩 · 직접 고른 색)은 `StampSelection.color`("#RRGGBB")에 넣는다. 이때 `tone` 은 가까운 밝기로 맞춘다(예전 앱 대비). 화이트 · 블랙을 고르면 `color` 를 비운다. 그리는 쪽은 `selection.ink`(`StampInk`) 하나만 쓴다.
  - `StampSelection.customText`(한글 · ENGLISH 스탬프 직접 쓴 문구, 없으면 nil = 기본 문구). 그리기는 `StampPreset.text(for:custom:)` 로만 해서 캔버스 · 카드 · 영상이 같은 글자를 쓴다.
  - `WorkoutCut.metrics`(1.2, Apple 건강 운동 데이터 `WorkoutMetrics` — 운동 시간 · 활동 칼로리 · 평균 심박, 없으면 nil · `decodeIfPresent` / `encodeIfPresent`, 0 이하 값과 빈 칸은 쓰지 않는다): 저장은 `CutStore.updateHealthMetrics` 로만. 같은 날 다시 남겨도 남긴다. 스탬프에는 `cut.stampMetrics` 로 넘긴다(`StampContext` 를 만드는 곳 — 컷 상세 · 월간 영상 — 에서 빠뜨리지 않는다). `WorkoutMetrics` 속성 이름 · 타입은 바꾸지 않는다. 1.3 에 선택 칸 `activityType`(`HKWorkoutActivityType.rawValue`) · `activityName`(스탬프용 짧은 영문 종목 이름)을 더했다 — 1.2 파일은 그대로 읽히고 1.2 앱은 모르는 칸을 무시한다. `hasNumbers` = 시간 · 칼로리 · 심박 중 하나라도 있음, `isEmpty` = 숫자도 종목도 없음.
  - `WorkoutCut.memo`(1.1, 한 줄 메모, 없으면 nil · `decodeIfPresent` / `encodeIfPresent`): 저장은 `CutStore.updateMemo` · `updateDetails` · `save(CutDraft.extras)` 로(앞뒤 공백 정리 · 80자 · 빈 글자는 nil, `CutExtras.cleaned`). 같은 날 다시 남겨도 메모는 남긴다(편집기가 이어서 보여 준다 — `StampEditorSeed.newCut`). 컷 상세(`CutMemoCard`)와 스탬프 편집기(`StampEditorExtras`, 입력칸 `CutMemoField` 공유)에만 보이고 카드 · 월간 영상에는 그리지 않는다.
  - 탭 상단 고정(즐겨찾기)은 컷 파일이 아니라 기기 UserDefaults(`StampPins.storageKey`)에 둔다.
  - `index.json` 을 읽지 못하면 덮어쓰지 않고 저장을 막는다 (`CutStore.storageProblem`). 이 보호를 없애지 않는다.
- 하루에 한 컷. 같은 날 다시 남기면 확인 후 바꾸고 이전 파일은 지운다.
- 오디오: 내장 BGM 은 넣지 않는다. 월간 영상은 `원본 현장 소리` / `무음` 두 가지만 (`RecapAudioMode`).
- 스탬프: 한글 감성 + 영어 미니멀 모두 기본 제공 (`StampPreset`). 사진 주인공을 가리지 않는 작은 타이포 · 라인 스타일.

## 개발 · 검증 환경
- **Mac 없음.** 클라우드/Windows 에서 Claude Code 로 코드 작성 → GitHub → GitHub Actions(macOS) 로 컴파일 · 시뮬레이터 검사.
- `.github/workflows/ios-build.yml` (`macos-26-intel`, 작업 150분): `main` push · PR · 수동 실행 때
  1) `DAYCUT.swiftpm` 시뮬레이터 빌드 2) 자체 점검(`-runSelfTest YES`) 3) 화면 캡처 4) UI 테스트 5) `screenshots` 브랜치에 결과 게시.
- 자체 점검(`App/DebugSelfTest.swift`, `DebugSelfTestStory.swift`, `DebugSelfTestFrames.swift`, `DebugSelfTestHabits.swift`, `DebugSelfTestWidget.swift`, `DebugSelfTestHealth.swift`, DEBUG 전용)은 임시 폴더에서 날짜 · 스탬프 글자 · 구간 계산, 사진 저장/다시 열기/바꾸기/삭제, 영상 1~3초 자르기(회전 메타데이터 포함), 깨진 기록 파일 보호, 스탬프 그림 위치, 9:16 사진/영상 카드, 월간 결산 영상(길이 · 꽉 채움 · 오버레이 방향)을 픽셀까지 확인한다. 저장 · 영상 처리 코드를 바꾸면 여기에 점검을 더한다.
- UI 테스트: `ci/project.yml`(XcodeGen, CI 전용)이 같은 앱 소스 + `ci/UITests` 로 Xcode 프로젝트를 만든다.
  **`DAYCUT.swiftpm` 에 새 최상위 폴더를 만들면 `ci/project.yml` sources 에도 추가한다.** UI 테스트가 찾는 accessibilityIdentifier 를 지우거나 바꾸지 않는다.
- 러너가 느려서 UI 테스트는 최소 15초 폴링(`waitFor`, `waitForLabelContaining`)을 쓰고, 실패한 테스트는 1번 다시 돌린다.
- UI 테스트 C 는 셋으로 나눠 각자 앱을 새로 켜고(`openNewCutEditor`) 실패하면 그 테스트만 다시 돈다. 캡처 접두사 `C1-` · `C2-` · `C3-`.
  C1 = 사진 → 스탬프 · 한 줄 메모 → 저장 → 재시작 유지 → 상세 → 삭제, C2 = 스탬프 편집 둘러보기(날짜 · 운동 기록 · 메모 탭 포함) → 저장하지 않고 나가기,
  C3 = 최소 스탬프로 저장 → 월간 영상 → 삭제. 사진 고르기는 `pickFirstPhoto`(누름이 빠지면 한 번 더), 월간 영상 대기는 `waitForRecapVideo`
  (버튼 · 요소만 5초마다, 완성 · 진행 중 · 오류 알림 세 상태, 알림이면 바로 실패)를 쓴다. 화면 전체(`descendants(.any)`)를 오래 훑는 대기는 새로 만들지 않는다.
  실패하면 screenshots 브랜치 `uitest/failures.txt` · `results.txt` · `*-zz-fail.png` 를 먼저 본다.
- 화면을 바꾸면 push 후 `screenshots` 브랜치 이미지를 직접 확인한다 (`git fetch origin screenshots`).
- 문서만 바꾼 push 는 커밋 메시지에 CI 건너뛰기 표시를 넣는다. 코드가 바뀐 커밋 메시지에는 그 표시를 (설명으로라도) 쓰지 않는다 — 메시지 어디에 있어도 CI 가 건너뛰어진다.
- 캡처용 실행 인자는 `App/LaunchOptions.swift` (DEBUG 전용).
- 월간 결산 영상 만들기 · 사진첩 저장은 `Features/Recap/RecapExportJob.swift` 가 `Task.detached` 로 메인 액터 밖에서 돌리고, 화면은 `RecapProgressOverlay`(진행률 `recap.progress` · 취소 `recap.cancel`)만 그린다. 영상 만드는 무거운 일을 메인 액터에서 하지 않는다.
- 내보내기가 디코딩 실패(`AVError.decodeFailed` -11821)로 끝나면 `StoryComposer.export` 가 같은 합성으로 한 번만 다시 내보낸다(시뮬레이터에서 가끔 한 번 나는 오류, 1.3).
- `-fastRecapExport YES`(DEBUG 전용, `LaunchOptions.fastRecapExport`)는 UI 테스트(`ci/UITests/DaycutUITests.swift`)만 넘긴다: 월간 영상을 432×768 · 15fps · 클립마다 0.5초 · 무음(`StoryExporter.RecapQuality.fastPreview`)으로 만든다. 화면 캡처 · 자체 점검 · 일반 실행에는 넘기지 않는다(원래 품질 `.full`).
- TestFlight 업로드는 `.github/workflows/testflight.yml` (수동 실행 전용, `ci/project.yml` 의 `DAYCUT` 스킴 · `ci/ExportOptions.plist`). PR · push 트리거를 붙이지 않는다. 시크릿 값을 로그에 찍지 않는다. 아카이브는 서명 없이(`CODE_SIGNING_ALLOWED=NO`) 만들고 서명은 내보내기에서 한다 (팀에 등록 기기가 없어 Development 프로파일을 만들 수 없다). 대체 수동 서명은 `ci/asc_signing.py`(앱 · 위젯 번들 ID 마다 프로파일, 위젯 App ID 가 없으면 만들고 App Groups 기능을 켠다). 서명 없는 아카이브에는 entitlements 가 없어서 내보내기 전에 `ci/Generated/*.entitlements` 로 ad-hoc 서명해 App Group 을 다시 넣는다 — 이 단계를 없애지 않는다. App Group `group.com.hanwool.daycut` 등록 · App ID 연결은 App Store Connect API 에 없어 개발자 포털에서 한다. HealthKit(1.2)은 앱 번들에만 넣는다(위젯은 HealthKit 을 쓰지 않는다) — ad-hoc 서명 단계가 앱에 있고 위젯에 없는지 확인하고, `asc_signing.py --healthkit-for com.hanwool.daycut` 이 App ID 에 HEALTHKIT 기능을 켠다.
- App Store 제출용 앱(`ci/project.yml`)은 **iPhone 전용**(`TARGETED_DEVICE_FAMILY: "1"`)이다. `Package.swift` 의 `.pad` 는 iPad Swift Playgrounds 실행용이라 그대로 둔다.
  개인정보 매니페스트 `Resources/PrivacyInfo.xcprivacy`: 추적 없음 · 수집 데이터 없음 · 이유가 필요한 API 는 UserDefaults(CA92.1, 앱 자기 설정)만.
  파일 시각(creationDate · modificationDate) · 디스크 여유 공간 · 부팅 시각(systemUptime) · 키보드 목록 API 를 새로 쓰면 매니페스트에 이유를 더한다.
  UI 테스트 단계와 TestFlight 아카이브 검사가 번들 안 `PrivacyInfo.xcprivacy` 와 `UIDeviceFamily = [1]` 을 확인한다.

## 절대 규칙
1. **실제 근거 없이 "빌드 성공", "동작 확인" 같은 표현을 쓰지 않는다.** 컴파일 · 시뮬레이터 동작은 GitHub Actions 결과, 실기기 동작은 사용자가 확인한 결과만 근거로 인정한다.
   검증 결과는 `docs/VERIFICATION.md` 표에 근거와 함께 기록한다.
2. **가짜 사용자 기록을 실제 데이터처럼 화면에 넣지 않는다.** 데이터가 없으면 빈 상태 화면을 보여 준다.
   `#Preview` 에 예시가 필요하면 이름으로 예시임을 드러내고(`PreviewSamples`), 앱 실행 경로에서는 쓰지 않는다.
3. 아직 구현되지 않은 기능은 `Models/FeatureFlags.swift` 로 끄고, UI 에서 **비활성 + "준비 중" 배지**로 표시한다.
4. 비밀 값(API 키 등)은 커밋하지 않는다. `.gitignore` 를 지킨다.
5. 음악 · 폰트 · 이미지 등 저작권이 있는 외부 자산을 넣지 않는다 (BGM 금지 방침).

## 구조
```
DAYCUT.swiftpm/   Swift Playgrounds 앱 패키지 (iPad Playgrounds · Mac Xcode 둘 다 이 폴더를 연다)
  Package.swift   앱 이름 · 번들 ID · 아이콘 · 권한(카메라 · 마이크 · 사진 추가). Apple 건강 권한 문구는 Playgrounds capabilities 에 없어 `ci/project.yml` 에만 있다
  App/            앱 진입점, 실행 인자(LaunchOptions), 자체 점검(DebugSelfTest)
  DesignSystem/   색 · 글꼴 · 간격 토큰(DCColor, DCFont, DCSpacing, DCRadius, DCLayout) + 공통 컴포넌트(접두사 DC)
  Models/         CutDay/CutMonth, WorkoutCut, WorkoutCategory, StampPreset, SportDoodle(종목 스티커 목록: 운동 소품 · 장비 두들), FeatureFlags
  Data/           CutRepository(JSON), CutStore(@Observable), MediaImporter(사진 저장 · 영상 트림), ThumbnailLoader
  Features/       Home(캘린더), AddCut(기록 추가 · 트림), Stamp(스탬프 편집 · 9:16 카드), CutDetail(상세 · 스탬프 바꾸기 · 삭제), Recap(월간 결산)
  Resources/      Assets.xcassets — 앱 아이콘 AppIcon (1024px 한 장, 원본 docs/DAYCUT-AppIcon-1024.png)
                  PrivacyInfo.xcprivacy — App Store 개인정보 매니페스트 (ci/project.yml 이 앱 번들 맨 위에 복사)
  Services/       Story(StampRenderer · StoryRenderer · StillClipWriter · StoryComposer · StoryExporter), PhotoLibrarySaver
DAYCUTWidget/     위젯 확장 DAYCUTWidget(WidgetKit, com.hanwool.daycut.widget) 코드 — ci/project.yml 에서만 빌드 (Swift Playgrounds 는 위젯을 만들 수 없다)
ci/               XcodeGen 설정 + UI 테스트 (CI 전용)
tools/sport-stickers/  종목 스티커(운동 소품 · 장비 손그림 두들 74종, 사람 그림 없음) 원본 design.py → SportStickerArt.swift 자동 생성 (생성 파일은 직접 고치지 않는다)
tools/doodle-stickers/ 스티커 탭 두들 83종(기분 15 · 블롭 표정 23 · 효과 20 · 데코 25) 원본 design.py → DoodleStickerArt.swift 자동 생성 (`python3 -I tools/doodle-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/DoodleStickerArt.swift`, 직접 고치지 않는다). 프리셋 id `st.<DoodleSticker rawValue>` 는 저장 파일에 들어가므로 바꾸지 않고, `GraphicSticker` rawValue 와 겹치면 안 된다. 모든 두들은 고정 포인트 색 채움 + 스탬프 색 테두리, 채움 위 눈 · 입 같은 디테일은 고정 진한 색(`inner`). 목록에서 뺄 두들은 case 를 지우지 말고 `isListed` 로 숨긴다. 블롭(`blob*`, 묶음 `StickerShelf.blob`)은 외곽선 없는 단색 덩어리 + 고정 차콜 표정이라 스탬프 색을 쓰지 않는다
docs/             개발 지침 원본, 검증 기록
```

## 코딩 규칙
- 화면은 기능별 작은 컴포넌트로 나눈다. 한 파일에 한 주요 View.
- 색 · 글꼴 · 간격은 반드시 `DCColor`, `DCFont`, `DCSpacing`, `DCRadius`, `DCLayout` 토큰을 쓴다. 하드코딩 금지.
- View 는 저장소 구현을 직접 알지 않는다. `@Environment(CutStore.self)` 만 쓴다.
- 사용자에게 보이는 문구: 한국어 해요체. 브랜드 · 스탬프 글자(`DONE.`, `14 CUTS` 등)는 영어 대문자 미니멀.
- 다국어(한국어 기본 + 영어): 화면 문구는 모두 `L10n.s("한국어 원문")` / 숫자가 들어가면 `L10n.f("…%lld…", n)` (`DesignSystem/L10n.swift`)로 쓰고, 같은 키의 영어를 `Resources/Localizable.xcstrings` 에 넣는다 (`Text("…")` · `String(localized:)` 는 앱 안 언어 설정을 따르지 않아 쓰지 않는다). 키가 빠지면 한국어가 그대로 보인다.
  - 날짜 · 월 표기는 `L10n.monthDay` · `monthName` · `monthYear` (12월 17일 ↔ December 17). `CutMonth.title`(2026.12) 숫자 제목은 두 언어 공통.
  - 언어 설정: 테마 · 언어 시트의 `AppLanguage`(시스템 따라가기 · 한국어 · English, UserDefaults `app.language`, 기본 시스템). 시트를 닫을 때 적용되고 `ThemedRoot` 가 화면 전체를 다시 그린다.
  - **번역하지 않는 것**: 스탬프 · 카드 · 영상에 그려지는 글자(한글 탭 문구, `이번 달 N번째`, `12월 17일` 한글 날짜 스티커, ENGLISH · 날짜 · 종목 배지, `1 CUT` · `DAYCUT.`), `DAYCUT` 브랜드 · 워터마크. 저장된 컷은 언어와 상관없이 같은 그림이어야 한다 (자체 점검 `localization` 이 확인).
  - 권한 안내 문구 영어는 `Resources/InfoPlist.xcstrings` (App Store 빌드 = `ci/project.yml`). 지원 언어(knownRegions)는 `ci/set_known_regions.py` 가 xcodegen 뒤에 넣는다.
  - UI 테스트 A~E 는 `-AppleLanguages (ko) -app.language system` 으로 한국어 고정, F 가 영어 스모크.
- 날짜: 앱 안 계산은 `Calendar.daycut`(그레고리력, 일요일 시작, 기기 시간대). 스탬프 날짜는 `2026.12.17 THU` 형식(`StampFormat`).
- 영상은 회전 메타데이터(`preferredTransform`)와 가로/세로 비율을 반드시 반영한다 (눕거나 찌그러지지 않게). 9:16 합성은 `StoryComposer` 하나로 한다.
- 스탬프는 `StampRenderer` 한 곳에서만 그린다. 스탬프 하나를 조각 이미지(`StampRenderer.piece`)로 그린 뒤 중심 · 크기 · 회전대로 얹고, 편집 캔버스(`Features/Stamp/StampEditCanvas.swift`) · 사진 카드 · 영상 오버레이 · 월간 영상이 모두 같은 조각 · 같은 계산을 쓴다. 1080×1920 기준 픽셀로 그리고, 모서리 빠른 위치는 인스타 스토리 위 · 아래 UI 자리(위 170 · 아래 250)를 비운다.
- 새 컷은 스탬프 없이(선택 없음) 편집을 시작한다(1.2, `StampEditorSeed.newCut`). 날짜 스탬프도 사용자가 날짜 탭에서 직접 붙인다. `StampSelection.newCutDefaults`(왼쪽 아래 `date.only`)는 자체 점검 그림 확인에만 남겨 둔다. 저장한 컷을 다시 열 때는 저장된 스탬프 · 프레임 · 메모 · 운동 데이터 그대로(`StampEditorSeed.editing`), [스탬프 저장]은 `CutStore.updateDetails` 로 한 번에 저장한다.
- 스탬프 편집기 고르기 칸 아래(저장 버튼 위)에 한 줄 메모 · Apple 건강에서 운동 불러오기(`Features/Stamp/StampEditorExtras.swift`)가 있다. 한 줄 메모는 카드를 누르면 뜨는 작은 입력 시트(`StampMemoSheet`, `stamp.memo` → `stamp.memoField` · `stamp.memoDone`)에서 쓴다 — 편집기 안에서 키보드에 맞춰 미리보기 · 버튼을 다시 배치하면 느린 시뮬레이터에서 화면 스레드가 멈추고 입력칸이 화면 밖으로 밀렸다(PR #31 CI). 편집기 배치는 키보드와 상관없이 그대로 둔다. 불러온 값은 편집 중인 `CutExtras` 만 바꾸고 캔버스 · 공유 카드의 데이터 프레임에 바로 반영된다(`StampEditorView.liveContext`). 접근성 ID `stamp.memo` · `stamp.memoField` · `stamp.memoDone` · `stamp.memoCancel` · `stamp.healthImport` · `stamp.healthClear` · `stamp.healthMetrics` · `stamp.healthMessage` (컷 상세는 `detail.*` 그대로, `CutHealthCard(idPrefix:)`). 월간 결산은 컷마다 붙인 스탬프만 합성한다 (날짜를 따로 얹는 옵션 없음).
- 프레임 스탬프(1.1, `Models/StampFrame.swift` · 그림 `Services/Story/StampRenderer+Frame.swift`): 에디토리얼 · 스포츠 데이터 · 레트로 필름 3종, 프리셋 id `frame.<StampFrame rawValue>`(저장 파일에 들어가므로 바꾸지 않는다), 묶음 `Group.frame`(탭이 아님 — 편집기 탭은 `Group.tabs`, 프레임은 컨트롤 맨 위 '프레임' 줄 `stamp.preset.frame.*` · `stamp.frame.none`).
  - 일반 스탬프처럼 `stamps` 배열의 `StampSelection` 으로 저장하되 한 컷에 하나, 배열 맨 앞. 위치 · 크기 · 회전 없이 늘 화면 전체로 그리고, `drawStamps` 가 다른 스탬프보다 먼저(맨 아래 겹) 그린다. 편집 캔버스는 `stamp.frame` 겹(손가락 입력 통과)으로 같은 그림을 보여 준다.
  - 글자 · 선 색 = 스탬프 색(기본 화이트, 밝은 화면엔 블랙 추천). 라임 `#C8FF00` · 앰버 `#FF9F2E` · REC 코랄 점은 고정. 글자는 `Insets` 안쪽(위 170 · 아래 250).
  - 프레임을 붙인 컷에도 기본 워터마크를 늘 얹는다(카드 · 영상 오버레이 · 월간 · 편집 캔버스 공통, 프레임으로 건너뛰는 규칙 없음).
  - 그림 속 글자(`DEC 25, 2026` · `DAY 11` · `TIME` …)는 `FrameFormat` 고정 영어 형식(화면 언어와 무관). 값이 없으면 그 칸은 빠진다. 기록 시각은 `StampContext.time`(그날 남긴 컷의 `createdAt`, `WorkoutCut.recordedTime`), 운동 데이터는 `StampContext.metrics`(`WorkoutMetrics` — 지금은 늘 비어 있음, 추후 HealthKit). 스포츠 데이터 행은 TIME · CALORIES · BPM 중 값 있는 칸만, 셋 다 없으면 DATE · START.
  - `StampPreset.isPro`(프레임 3종 true) + `FeatureFlags.proStampLock`(false): 지금은 누구나 고를 수 있고 PRO 같은 유료 표시는 화면 · 접근성에 넣지 않는다(1.2, 결제가 없으므로). 데이터는 StoreKit 잠금 단계에서 쓰니 지우지 않는다.
- 연속 기록(`Models/Streak.swift`, `StreakCalculator`): 오늘 기록이 있으면 오늘부터, 없으면 어제부터 센다. 홈 `home.streak`(0이면 숨김).
- 1.4 화면 다듬기(기능 · 데이터 변경 없음): 홈 머리글은 `DAYCUT.` + 테마 · 설정 아이콘만(슬로건 없음), 연속 기록(`home.streak`, 읽는 이름 "N일 연속") · 컷 수(`home.cutCount`)는 월 제목 줄 오른쪽 작은 글자. 캘린더 빈 칸은 테두리 없는 `DCColor.cellSurface`, 오늘은 포인트 색 `DCLayout.todayStroke` 테두리, 썸네일 칸은 위쪽 `DCColor.scrim` 그라데이션. 컷 상세의 다시 남기기(`detail.retake`) · 삭제(`detail.delete`)는 오른쪽 위 `···` 메뉴(`detail.more`) 안 — UI 테스트 `deleteFromDetail` 이 메뉴를 먼저 연다. 아래 고정 버튼 두 개는 키보드가 떠 있는 동안 숨긴다(메모 [저장]을 가리지 않게). 메모 · Apple 건강은 `DCLayout.compactRowHeight` 한 줄 행(`CutHealthCard` 는 상세 · 스탬프 편집기 공용). 리캡 만들기 전 미리보기는 최근 4컷 콜라주(`Features/Recap/RecapCollagePreview.swift`, `recap.collage`). 인트로 카드(`StoryRenderer.titleCard`)는 가장 최근 컷 썸네일을 흐리게 + 딤(`introDim`) 배경, 요약 한 줄(`StoryExporter.introSummary`: 가장 많이 남긴 종목 · 불러온 운동 시간 합, 없으면 안 그림). 사진 없는 카드의 제목 자리(왼쪽 96px · 높이 42%)는 그대로. 스탬프 편집기 탭은 `DCUnderlineTab`, 색은 동그라미(`DCLayout.swatchSize`), 빠른 위치는 한 덩어리 세그먼트, 아래 버튼은 한 줄(공유 아이콘 `stamp.share` + `stamp.save`). 워터마크는 그대로 둔다 — 자체 점검이 불투명도 · 크기 · 위치와 함께 편집 미리보기(절반 크기) 겹이 내보내기와 같은 자리인지 보는데, 굵기를 semibold 로 낮추면 크기별 글꼴 변형이 달라 어긋난다(PR #35 첫 CI).
- 위젯(1.1, `DAYCUTWidget/`): 홈 화면 작은 크기(오늘 썸네일 · 종목 · 연속 / 아직이면 "오늘의 컷 남기기") · 잠금 화면 원형(연속 일수, 0이면 빈 링) · 사각. 위젯은 컷 파일을 열지 않고 App Group(`group.com.hanwool.daycut`)의 요약 JSON(`WidgetSnapshot`, UserDefaults 키 `widget.snapshot`)과 `today-thumb.jpg`(긴 변 600px · 100KB 이하)만 읽는다. 앱은 `WidgetSyncModifier`(`Services/WidgetSync.swift`)로 컷 목록 · 테마 · 언어 · 날짜가 바뀔 때와 앱 활성화 때 요약을 다시 쓰고 `WidgetCenter.reloadAllTimelines()` 한다. 위젯은 자정에 `WidgetSnapshot.adjusted(to:)` 로 "오늘 아직" · 연속을 맞춘다. 위젯 확장이 함께 컴파일하는 앱 파일은 `ci/project.yml` 의 DAYCUTWidget sources 에 하나씩 적혀 있다(`WidgetSnapshot` · `CutDay` · `WorkoutCategory` · `DCTokens` · `AppTheme` · `L10n`) — 그 파일에 앱 전용 타입(CutStore 등)을 쓰지 않는다. 위젯 색은 `DCPalette(theme:)`(앱 `DCColor` 와 같은 토큰)로만 쓴다. 위젯 주소 `daycut://add`(오늘의 컷 남기기) · `daycut://today`(오늘 컷 상세, 없으면 남기기)는 `DaycutLink` · `HomeView.onOpenURL` 에서 받는다(URL scheme 은 `ci/project.yml` Info.plist).
- Apple 건강(1.2, `Services/HealthWorkoutImporter.swift` · 컷 상세 `Features/CutDetail/CutHealthCard.swift`): 읽기만(운동 · 활동 칼로리 · 심박), 쓰기 권한은 요청하지 않는다(`requestAuthorization(toShare: [])`). 다만 HealthKit entitlement 가 있으면 App Store Connect 가 읽기 전용이어도 `NSHealthUpdateUsageDescription` 을 요구하므로(업로드 오류 90683) `ci/project.yml` Info.plist 에 문구만 둔다 — ios-build.yml · testflight.yml 이 두 문구가 모두 있는지 검사한다. [Apple 건강에서 운동 불러오기](컷 상세 `detail.healthImport` · 스탬프 편집기 `stamp.healthImport`)를 누르기 전에는 `HKHealthStore` 를 만들지도 권한을 묻지도 않는다. entitlement · `NSHealthShareUsageDescription` 이 없는 빌드(Swift Playgrounds · SwiftPM)는 `isAvailable == false` → 안내만. 그날(기기 시간대) 시작한 운동을 컷 시각에 가까운 순으로 보여 주고, 평균 심박 = 운동 구간 heartRate 평균, 칼로리 = `workout.statistics(for: activeEnergyBurned)` 합(없으면 nil). 운동 종류 → 종목은 `WorkoutCategory(healthActivity:)`, 컷에 종목이 없을 때만 채운다. 스탬프 종목 이름(1.3, `HealthWorkoutImporter.activityName(for:sourceName:)`)은 ① 종목으로 맞으면 `WorkoutCategory.englishTitle` ② DAYCUT 에 없는 워치 운동은 `otherActivityNames` 이름표(댄스 → `DANCE` · 스키 → `SKI` …) ③ 기록 앱 · 기기 이름(대문자) ④ `WORKOUT`. 읽기 거부는 알 수 없어 빈 목록이면 기록 없음 + 건강 앱 권한을 함께 안내한다. 시뮬레이터 UI 테스트는 버튼이 보이는지만 보고 누르지 않는다. 데이터는 기기 안 컷 파일에만 저장한다.
- 오늘의 컷 알림(`Services/ReminderScheduler.swift`, 설정 시트 `Features/Settings/SettingsSheet.swift` · 홈 톱니 `home.settings`): 기본 꺼짐 · 20:00(UserDefaults `reminder.enabled` · `reminder.hour` · `reminder.minute`). 알림 권한은 토글을 켤 때만 묻고, 거부되면 토글을 끄고 설정 앱 열기를 안내한다. 앞으로 7일치를 `daycut.daily-reminder.<yyyy-MM-dd>` 로 예약하되 컷이 있는 날 · 지난 시각은 건너뛰고, 앱 활성화 · 컷 저장/삭제 · 설정 변경 때 `reschedule` 로 다시 맞춘다. 권한이 없으면 예약을 지우기만 한다.
- 자동 리캡(1.3, `Models/RecapPeriod.swift` · `Services/AutoRecapScheduler.swift` · 설정 `Features/Settings/AutoRecapSection.swift`): 기본 꺼짐(UserDefaults `autoRecap.enabled` · `autoRecap.cadence` · `autoRecap.lastSeenPeriod`). 켤 때만 알림 권한을 묻고(오늘의 컷 알림과 같은 권한), 꺼져 있으면 예약하지 않는다. 주기 매주(월~일, 기본) · 2주(2024-01-01 월요일부터 14일씩) · 매월 — 무료는 매주만, 나머지는 `FeatureFlags.autoRecapExtendedCadence` 로 잠금 + "준비 중" 안내(PRO 같은 유료 표시는 하지 않는다). 알림은 식별자 `daycut.weekly-recap` 하나만, 다음 기간 첫날 21:00(`AutoRecapScheduler.notifyHour`, 1.5 — 매주면 월요일 오후 9시: 오늘의 컷 알림 20:00 과 1시간 간격, 일요일 밤 운동까지 지난주에 들어감)에 막 끝난 기간(컷이 있고 · 마지막으로 본 기간이 아니고 · 알릴 시각 전) 또는 지금 기간을 예약한다 — 알릴 시각이 지난 기간은 다시 예약하지 않아 같은 기간을 두 번 알리지 않는다. 알림을 누르면 `RecapNotificationDelegate`(DaycutApp.init 에서 연결) → `RecapRouter` → 홈이 `RecapView(period:autoMake: true)` 를 열어 바로 만들고 그 기간을 본 기간으로 남긴다. `RecapView` 는 `RecapPeriod` 로 일반화했지만 월간(`init(month:)`) 화면 · `recap.*` 저장 키 · 접근성 ID(`recap.month` 등)는 그대로이고, 주간 제목은 `recap.period`. 내보내기는 `StoryExporter.exportRecap(period:)`(월간과 같은 스탬프 · 워터마크 규칙, 월간 파일 이름 그대로). 기간 계산은 날짜 숫자만 쓰는 순수 함수라 시간대 · 일광 절약과 무관하고, 경계 · 중복 알림 방지는 자체 점검 `DebugSelfTestRecap.swift`(`recapPeriod`)가 확인한다. 캡처용 `-openWeeklyRecap YES` 는 이번 주 화면을 만들지 않고 연다.
- 1.5 컷 상세 종목 바꾸기: 정보 줄 종목은 버튼(`Features/CutDetail/CutCategoryButton.swift`, `detail.category`, 종목 아이콘 · 이름 · `chevron.down`, 종목이 없으면 "종목 고르기") → 기록 추가와 같은 `CategoryPicker`(`addCut.category.<rawValue>`) 시트 → 고르면 `CutStore.updateCategory` 로 바로 저장하고 닫힌다(같은 종목을 다시 누르면 종목 없음). 날짜 + 종목 스탬프 · 프레임의 종목 글자는 그릴 때 `StampContext.category` 를 읽으므로 따로 고치지 않는다. 달력 칸 접근성 라벨 끝에 종목 이름이 붙는다("…, 기록 있음, 러닝"). [스탬프 바꾸기] 안에는 종목 버튼을 두지 않는다.
- 1.5 기록 추가 구도 맞추기(`Models/CutFraming.swift` 계산 · `Services/MediaFraming.swift` 굽기): `AddCutView` 9:16 미리보기(`addCut.canvas`, 접근성 값 "기본 구도" / "확대 N%, 위치 옮김")에서 핀치 확대(1~4배) + 끌어 옮기기(늘 칸을 꽉 채움, 회전 없음). [초기화](`addCut.framingReset`)는 확대 · 이동했을 때만. [다음] 때 굽는다 — 사진은 보이는 부분만 원본 해상도로 잘라 두고, 영상은 고른 구간만 `AVMutableVideoComposition` 으로 잘라 임시 파일로(`preferredTransform` 을 먼저 적용해 화면 방향 그대로, 소리 트랙 유지, 1080×1920 이하 짝수, 같은 구도 · 구간이면 다시 굽지 않음). 스탬프 편집 · `CutStore.save` 는 구운 파일을 원본처럼 쓴다 — `WorkoutCut` 저장 형식 · 스탬프 편집 제스처 · `StoryRenderer` · `StoryExporter` · 월간 리캡은 그대로. 기본 구도면 굽지 않고 예전처럼 원본 그대로 저장한다.
- 운동 기록 스탬프(1.3, 탭 `stamp.group.metrics` "운동 기록" / WORKOUT — 날짜 다음, 프리셋 `metrics.line` · `metrics.stack` · `metrics.kcal` · `metrics.sport`, 양식 `MetricsStampStyle`): 프레임 밖에서도 Apple 건강 값(`StampContext.metrics`)을 자유 스탬프(끌기 · 크기 · 회전 · 색)로 붙인다. 글자는 `Models/MetricsStampFormat.swift` 고정 영문 대문자(`1H 45M` · `45 MIN` · `668 KCAL` · `137 BPM`, 종목 이름 = `activityName`, 없으면 숫자가 있을 때만 컷 종목 영문), 그림은 `Services/Story/StampRenderer+Metrics.swift` 하나(`layoutLines` 의 `.metrics` 분기 — 캔버스 · 칩 · 카드 · 영상 모두 이 경로). 값이 없으면 `StampContext.metricsHint` 로 정한다: `.none`(9:16 카드 · 영상 · 상세, 기본) 아무것도 그리지 않음 · `.sample`(편집기 칩) 흐린 `--` 자리표시 · `.guide`(편집기 캔버스 · 고르기 칸, `StampEditorView.editingContext`) 흐린 안내 "Apple 건강에서 운동을 불러오면 표시돼요". 가짜 숫자는 그리지 않는다. 무료 기능이라 칩에 준비 중 · 유료 표시를 넣지 않는다. 편집기 탭은 7개(운동 기록 · 메모 추가)라 한 줄 → 네 개씩 → 세 개씩 중 화면에 들어가는 첫 배치(`ViewThatFits`, `StampControls.groupTabRows`).
- 한 줄 메모 스탬프(1.3, 탭 `stamp.group.memo` "메모" / MEMO — 운동 기록 다음, 프리셋 `memo.plain` · `memo.label` · `memo.quote`, 양식 `MemoStampStyle`): 컷의 한 줄 메모(`WorkoutCut.memo` · `CutExtras.memo`, 저장 형식 그대로)를 자유 스탬프로 붙인다. 메모를 써도 저절로 붙지 않는다 — 사용자가 메모 탭에서 고를 때만. 값은 `StampContext.memo`(`WorkoutCut.stampMemo` · `CutExtras.stampMemo` = `cleanedMemo`) — `StampContext` 를 만드는 곳(편집기 `liveContext` · 컷 상세 · 월간/주간 영상 `StoryExporter.recapItems`)에서 빠뜨리지 않는다. 편집기에서 메모를 고치면 캔버스 메모 스탬프가 바로 바뀐다. 그림은 `Services/Story/StampRenderer+Memo.swift` 하나(`layoutLines` 의 `.memo` 분기): 메모 글자 그대로(번역 안 함), 스탬프 색, 길면 자동 줄바꿈하고 세 줄(`memoMaxLines`)을 넘으면 글자를 줄인다. 라벨은 반투명 둥근 바탕(밝은 글자 → 어두운 바탕), 인용은 왼쪽 세로 바. 메모가 없으면 `StampContext.memoHint`(`MetricsStampHint` 재사용): `.none` 아무것도 안 그림(조각 없음) · `.sample` 칩 흐린 "오늘의 한 줄" · `.guide` 캔버스 흐린 "한 줄 메모를 쓰면 표시돼요".
- 스탬프 추가 탭은 한 줄 5개(`Models/StampEditorTab.swift`): 날짜 `stamp.group.dateSport` · 문구 `stamp.group.phrase`(ENGLISH → 한글 프리셋을 한 줄로) · 운동 기록 · 메모 · 스티커. 종목 그림 스티커(`.sport`)는 탭에서만 빠졌고 `StampPreset.Group` · 프리셋 id · 읽기 · 그리기는 그대로다 — 이미 붙인 종목 스티커가 있는 컷은 날짜 탭으로 연다. 묶음(`Group`)은 저장 데이터용이라 지우지 않는다.
- 무료 버전 워터마크(`FeatureFlags.exportWatermark`)는 `StampRenderer+Watermark.swift` 의 `drawWatermark` 하나로 내보내기(사진 · 영상 · 월간)와 편집 캔버스 · 컷 상세 미리보기에 같은 자리로 그린다. 자리는 `Watermark.right` · `Watermark.bottom`(스탬프 여백 `Insets` 와 별개). 38pt 흰 글자 + 아이콘을 반투명 다크 캡슐(`#0A0A0C` 52%, 흰 16% 2px 테두리, 여백 20 · 12)로 감싸고, 그림자는 캡슐에만 준다. 자체 점검은 캡슐 자리(`watermarkCapsuleRect`)를 본다.
- 영상 오버레이는 캔버스 전체 크기 레이어로 얹는다 (`AVVideoCompositionCoreAnimationTool` 좌표 뒤집힘을 피하려고). 위치를 바꾸면 자체 점검의 픽셀 확인이 통과하는지 본다.
- Swift 언어 모드 5 (`swift-tools-version: 5.9`). 무거운 파일 · 영상 처리는 메인 스레드 밖(`MediaImporter` async)에서 한다.

## 디자인 방향
- 성별 · 종목에 치우치지 않는 중성적 미니멀 스포츠/에디토리얼.
- 다크 고정: 거의 검정 바탕 + 오프화이트 글자 + 포인트 1색(라임 `DCColor.accent`). 시스템 서체만 사용, 숫자는 고정폭.

## Swift Playgrounds 호환 규칙
- 모든 Swift 파일은 `DAYCUT.swiftpm/` 아래에 둔다. 외부 패키지 의존성은 꼭 필요할 때만 추가한다.
- 앱 확장(위젯 등)이 필요한 기능은 Playgrounds 에서 만들 수 없다. 추가 전에 사용자에게 Mac 필요 여부를 알린다.
- 권한은 Package.swift capabilities 와 `ci/project.yml` Info.plist 문구를 함께 바꾼다.
