# CLAUDE.md — DAYCUT (데이컷)

> 기획 · 화면 · 기술 방침의 원본은 `docs/DAYCUT-개발지침.md` (MVP 1.0), 스티커 · 앱 테마 개편은 `docs/DAYCUT-스티커-테마-개선지침.md`. 이 파일은 그 지침을 코드로 옮길 때의 작업 규칙이다.

## 프로젝트 개요
- 앱 이름: **DAYCUT** (데이컷) · 슬로건 `RECORD DAILY. RELIVE MONTHLY.`
- 매일 운동한 순간을 사진 1장 또는 1~3초 영상으로 남기고, 한 달 기록을 9:16 숏폼 영상으로 만드는 iOS 네이티브 앱 (SwiftUI)
- 최소 지원: iOS 17 (Observation, PhotosUI, AVFoundation)
- 번들 ID: `com.hanwool.daycut`
- 저장: 회원가입 · 서버 없이 기기 안 `Documents/cuts/` 에 저장한다.
  - `index.json` = 모든 컷의 메타데이터 (`JSONCutRepository`), 미디어 = `cuts/yyyy-MM/<id>.jpg|mp4`, 썸네일 = `<id>-thumb.jpg`
  - 사진첩 원본을 지워도 기록이 깨지지 않도록 앱 폴더에 복사본을 둔다.
  - `WorkoutCut` · `CutMedia` · `StampSelection` 의 속성 이름 · 타입, `WorkoutCategory` rawValue, `StampPreset.id` 는 저장 파일에 들어간다. 바꾸기 전에 기존 파일을 읽는 방법(`formatVersion`)을 먼저 정한다.
    새 종목 · 스탬프는 새 rawValue / id 로 덧붙인다 (`WorkoutCategory` 는 `other` 앞, 스티커 id 는 `gfx.<GraphicSticker>` · `sport.<WorkoutCategory>`).
  - `index.json` 을 읽지 못하면 덮어쓰지 않고 저장을 막는다 (`CutStore.storageProblem`). 이 보호를 없애지 않는다.
- 하루에 한 컷. 같은 날 다시 남기면 확인 후 바꾸고 이전 파일은 지운다.
- 오디오: 내장 BGM 은 넣지 않는다. 월간 영상은 `원본 현장 소리` / `무음` 두 가지만 (`RecapAudioMode`).
- 스탬프 편집 탭: `스티커`(그래픽) · `종목` · `날짜` · `한글` · `ENGLISH` (`StampPreset.Group`, rawValue 는 UI 테스트 식별자라 바꾸지 않는다).
  - 텍스트 스탬프(한글 · ENGLISH)는 잡지 캡션 · 룩북 느낌: `// 012` 번호, 얇은 본문(영어는 소문자 · 이탤릭 · 넓은 자간), 가는 선, `날짜 · today's cut.`
  - 날짜 스탬프는 기록하는 그날을 자동으로 쓴다: `2026.12.17 THU`(+종목 아이콘), `12월 18일`, `DEC 18`, `FRI, DEC 18`.
  - 그림 스티커(그래픽 10종 · 종목 12종)는 `Services/Story/StickerArt*.swift` 벡터 그림. 이모지 · 외부 이미지 · SF Symbol 하나만 띄우는 스티커는 쓰지 않는다.
    투명 PNG 스티커는 `StickerSource.image(name:)` 로 얹을 수 있다 (번들에 없으면 그리지 않는다). 직접 만들거나 라이선스가 확실한 그림만 넣는다.

## 개발 · 검증 환경
- **Mac 없음.** 클라우드/Windows 에서 Claude Code 로 코드 작성 → GitHub → GitHub Actions(macOS) 로 컴파일 · 시뮬레이터 검사.
- `.github/workflows/ios-build.yml` (`macos-26-intel`, 작업 150분): `main` push · PR · 수동 실행 때
  1) `DAYCUT.swiftpm` 시뮬레이터 빌드 2) 자체 점검(`-runSelfTest YES`) 3) 화면 캡처 4) UI 테스트 5) `screenshots` 브랜치에 결과 게시.
- 자체 점검(`App/DebugSelfTest.swift`, `DebugSelfTestStory.swift`, `DebugSelfTestStickers.swift`, DEBUG 전용)은 임시 폴더에서 날짜 · 스탬프 글자 · 구간 계산, 사진 저장/다시 열기/바꾸기/삭제, 영상 1~3초 자르기(회전 메타데이터 포함), 깨진 기록 파일 보호, 스탬프 그림 위치, 그림 스티커(전부: 모서리 · 위아래 여백 · 색 · 다이컷 테두리), 날짜 · 텍스트 스탬프가 캔버스를 넘치지 않는지, 앱 테마(대비 · 저장), 9:16 사진/영상 카드, 월간 결산 영상(길이 · 꽉 채움 · 오버레이 방향)을 픽셀까지 확인한다. 저장 · 영상 처리 · 스티커 코드를 바꾸면 여기에 점검을 더한다.
  자체 점검은 스티커 모음 · 9:16 카드 모음 PNG(`daycut-stickers.png`, `daycut-stamp-cards.png`)를 앱 임시 폴더에 남기고, CI 가 screenshots 브랜치에 올린다 → 스티커 그림을 바꾸면 이 그림을 직접 본다.
- UI 테스트: `ci/project.yml`(XcodeGen, CI 전용)이 같은 앱 소스 + `ci/UITests` 로 Xcode 프로젝트를 만든다.
  **`DAYCUT.swiftpm` 에 새 최상위 폴더를 만들면 `ci/project.yml` sources 에도 추가한다.** UI 테스트가 찾는 accessibilityIdentifier 를 지우거나 바꾸지 않는다.
- 러너가 느려서 UI 테스트는 최소 15초 폴링(`waitFor`, `waitForLabelContaining`)을 쓰고, 실패한 테스트는 1번 다시 돌린다.
  실패하면 screenshots 브랜치 `uitest/failures.txt` · `results.txt` · `*-zz-fail.png` 를 먼저 본다.
- 화면을 바꾸면 push 후 `screenshots` 브랜치 이미지를 직접 확인한다 (`git fetch origin screenshots`).
- 문서만 바꾼 push 는 커밋 메시지에 CI 건너뛰기 표시를 넣는다. 코드가 바뀐 커밋 메시지에는 그 표시를 (설명으로라도) 쓰지 않는다 — 메시지 어디에 있어도 CI 가 건너뛰어진다.
- 캡처용 실행 인자는 `App/LaunchOptions.swift` (DEBUG 전용).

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
  Package.swift   앱 이름 · 번들 ID · 아이콘 · 권한(카메라 · 마이크 · 사진 추가)
  App/            앱 진입점, 실행 인자(LaunchOptions), 자체 점검(DebugSelfTest)
  DesignSystem/   색 · 글꼴 · 간격 토큰(DCColor, DCFont, DCSpacing, DCRadius, DCLayout) + 공통 컴포넌트(접두사 DC)
  Models/         CutDay/CutMonth, WorkoutCut, WorkoutCategory, StampPreset, FeatureFlags
  Data/           CutRepository(JSON), CutStore(@Observable), MediaImporter(사진 저장 · 영상 트림), ThumbnailLoader
  Features/       Home(캘린더), AddCut(기록 추가 · 트림), Stamp(스탬프 편집 · 9:16 카드), CutDetail(상세 · 스탬프 바꾸기 · 삭제), Recap(월간 결산)
  Services/       Story(StampRenderer · StoryRenderer · StillClipWriter · StoryComposer · StoryExporter), PhotoLibrarySaver
ci/               XcodeGen 설정 + UI 테스트 (CI 전용)
docs/             개발 지침 원본, 검증 기록
```

## 코딩 규칙
- 화면은 기능별 작은 컴포넌트로 나눈다. 한 파일에 한 주요 View.
- 색 · 글꼴 · 간격은 반드시 `DCColor`, `DCFont`, `DCSpacing`, `DCRadius`, `DCLayout` 토큰을 쓴다. 하드코딩 금지.
- View 는 저장소 구현을 직접 알지 않는다. `@Environment(CutStore.self)` 만 쓴다.
- 사용자에게 보이는 문구: 한국어 해요체. 브랜드 글자(`DAYCUT.`, `14 CUTS` 등)는 영어 대문자 미니멀, 영어 텍스트 스탬프(`done.`, `still moving.`)는 소문자.
- 날짜: 앱 안 계산은 `Calendar.daycut`(그레고리력, 일요일 시작, 기기 시간대). 스탬프 날짜는 `2026.12.17 THU` 형식(`StampFormat`).
- 영상은 회전 메타데이터(`preferredTransform`)와 가로/세로 비율을 반드시 반영한다 (눕거나 찌그러지지 않게). 9:16 합성은 `StoryComposer` 하나로 한다.
- 스탬프 · 스티커는 `StampRenderer` 한 곳에서만 그린다 (편집 미리보기 · 스티커 타일 · 사진 카드 · 영상 오버레이가 같은 함수를 쓴다). 1080×1920 기준 픽셀로 배치하고 인스타 스토리 위 · 아래 UI 자리(위 170 · 아래 250)를 비운다.
  그림 스티커는 최대 420×300(1080 기준) 칸에 비율대로 맞추고, 다이컷 테두리(스탬프 색 화이트/블랙) + 옅은 그림자를 두른다.
- 영상 오버레이는 캔버스 전체 크기 레이어로 얹는다 (`AVVideoCompositionCoreAnimationTool` 좌표 뒤집힘을 피하려고). 위치를 바꾸면 자체 점검의 픽셀 확인이 통과하는지 본다.
- Swift 언어 모드 5 (`swift-tools-version: 5.9`). 무거운 파일 · 영상 처리는 메인 스레드 밖(`MediaImporter` async)에서 한다.

## 디자인 방향
- 성별 · 종목에 치우치지 않는 중성적 미니멀 스포츠/에디토리얼.
- 앱 테마는 사용자가 고른다 (홈 위 팔레트 버튼 → `Features/Theme/ThemeSheet.swift`): 바탕 다크(기본) / 라이트 + 포인트 1색(기본 5종: 네온 라임(기본) · 코랄 핑크 · 스카이 블루 · 라벤더 · 웜 오렌지, 또는 `ColorPicker` 사용자 색).
  - 테마 값은 `Models/AppTheme.swift`(색 계산), 저장은 `DesignSystem/ThemeStore.swift`(UserDefaults `dc.theme.*`). `DCColor` 가 지금 테마에서 색을 꺼낸다 → 화면 코드는 계속 `DCColor` 만 쓴다.
  - 포인트 위 글자는 `DCColor.onAccent`(밝기에 따라 검정/흰색 자동), 바탕 위 포인트 글자 · 테두리는 `DCColor.accentForeground`(대비 3:1 이상으로 보정). 포인트 색을 글자 색으로 직접 쓰지 않는다.
  - 시트 · 전체 화면 표시는 `.dcThemed()` 를 붙인다. 사진 위 글자(캘린더 썸네일 숫자 등)는 테마와 상관없이 `DCColor.stampWhite`.
- 시스템 서체만 사용, 숫자는 고정폭. 월간 영상 인트로 카드 · 스탬프 · 스티커처럼 내보내는 그림은 테마와 상관없이 같은 색이다.

## Swift Playgrounds 호환 규칙
- 모든 Swift 파일은 `DAYCUT.swiftpm/` 아래에 둔다. 외부 패키지 의존성은 꼭 필요할 때만 추가한다.
- 앱 확장(위젯 등)이 필요한 기능은 Playgrounds 에서 만들 수 없다. 추가 전에 사용자에게 Mac 필요 여부를 알린다.
- 권한은 Package.swift capabilities 와 `ci/project.yml` Info.plist 문구를 함께 바꾼다.
