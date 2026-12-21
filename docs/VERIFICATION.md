# 검증 기록

근거 없는 "빌드 성공 · 동작 확인"은 쓰지 않는다. 컴파일 · 시뮬레이터 결과는 GitHub Actions 실행 번호, 실기기 결과는 사용자가 확인한 날짜와 기기를 적는다.

| 날짜 | 항목 | 결과 | 근거 |
|---|---|---|---|
| 2026-12-17 | 1~3단계 첫 코드 (패키지 · 모델 · 저장소 · 홈 캘린더 · 기록 추가 · 상세) | 미확인 | 첫 Actions 실행(PR #1)은 계정 결제 한도로 작업이 시작되지 않음 — 컴파일 근거 없음 |
| 2026-12-17 | 1~5단계 전체 코드 iOS 시뮬레이터용 컴파일 (커밋 9acf91b) | ✅ 통과 | Actions 실행 50068232994 (2번째 시도) — "Build for iOS Simulator" · "Confirm app was produced" 성공 |
| 2026-12-17 | 자체 점검 (같은 실행) | ❌ 9:16 영상 카드에서 멈춤 | 통과: dates · stamps · trim · stampRender · photo · video(2.00s, 3.00s) · corrupt · stampUpdate · photoCard. videoCard 는 내보내기 길이 · 크기 점검은 지났고, 점검 도구의 장면 읽기(AVAssetImageGenerator, 오차 0)가 -12780 으로 실패. recap 과 UI 테스트는 실행 안 됨 |
| 2026-12-17 | 날짜만 스탬프 추가 + 점검 도구 수정 (커밋 e8f52c7) 컴파일 | ✅ 통과 · 자체 점검 ❌ | Actions 실행 50073222944 — 컴파일 성공. 자체 점검은 같은 9개 통과 후 videoCard 에서 같은 -12780. 장면 읽기 대체 경로 메시지가 없어 장면 읽기가 원인이 아님을 확인 → 다음 실행에서 단계 이름을 남기도록 수정 |
| 2026-12-17 | 컴파일 · 자체 점검 · UI 테스트 (커밋 d262754) | 컴파일 ✅ · 자체 점검 9/11 · UI 테스트 2/3 | Actions 실행 50076785151 — 자체 점검 videoCard · recap 이 `insert video 0: AVFoundationErrorDomain -11800 <- -12780` 로 실패 (트랙의 asset 이 먼저 풀림 → asset 을 함께 들도록 수정). UI 테스트 A(빈 홈 · 달 이동) · B(기록 추가 화면) 통과, C 는 사진 고르기 화면(사진은 보임)에서 사진 칸을 찾지 못함 → 위치로 누르는 대체 경로 추가. 화면 캡처 3장 · UI 캡처는 screenshots 브랜치 |
| 2026-12-17 | 컴파일 · 자체 점검 · UI 테스트 (커밋 811881c) | 컴파일 ✅ · 자체 점검 멈춤 · UI 테스트 2/3 | Actions 실행 50085695631 — 타임라인 넣기는 통과, 영상 내보내기 중 앱이 끝남(자체 점검 videoCard 에서 출력 끊김, UI 테스트 C 는 월간 영상 만들기에서 앱 연결 끊김). UI 테스트 C 는 사진 고르기 → 스탬프(날짜만 칩 `2026.12.17 THU` 아이콘 없음 확인) → 저장(1 CUT) → 앱 재시작까지 통과. 기본 합성기 + CoreAnimationTool 대신 Core Image 합성기로 교체 |
| 2026-12-17 | **1~5단계 전체 + 날짜만 스탬프** (커밋 9cc9c99) | ✅ 시뮬레이터 CI 모두 통과 | Actions 실행 50098883871 (iPhone 17 Pro 시뮬레이터, iOS 26.5, Xcode 26.6) — 컴파일 ✅ · 자체 점검 11/11 `SELFTEST PASS` (videoCard ok, recap 6.10s · 컷만 5.50s) · UI 테스트 A · B · C 모두 첫 시도 통과 (C: 사진 고르기 → 스탬프 NO ZERO DAY · 블랙 · 오른쪽 위 → 날짜만 칩 오늘 날짜 확인 → 저장 → 재시작 → 월간 영상 만들기 → 상세에서 스탬프 유지 확인 → 삭제). 화면 캡처는 screenshots 브랜치 |
| 2026-12-18 | **스티커 · 테마 개선** (커밋 780675a): 그래픽 스티커 9종 · 종목 스티커 13종(축구 · 배드민턴 · 탁구 · 복싱 추가) · 한글/영문 날짜 스티커 · 모던 글자 스탬프 · 편집기 5탭 · 앱 테마(다크/라이트 · 포인트 5색 + 직접 고르기) | ✅ 시뮬레이터 CI 모두 통과 | Actions 실행 50159925178 (iPhone 17 Pro 시뮬레이터, iOS 26.5) — 컴파일 ✅ · 자체 점검 13/13 `SELFTEST PASS` (기존 11개 + 새 점검 2개: stickerRender — 스티커 25종 모서리 위치 · 화이트/블랙 테두리 · 컬러 포인트 · 대표 색 · 캔버스 2배에서 2배 크기 · 칩 그림; theme — 포인트 색 위 글자 대비 4.4 이상 · 바탕 위 강조색 3 이상 · 저장/다시 열기/되돌리기) · UI 테스트 A · B · C · D 모두 첫 시도 통과 (C: 스티커 · 종목 · 날짜(오늘 `12월 17일` · `DEC 17` 확인) · ENGLISH 탭 · D: 라이트 + 코랄 → 홈 반영 → 재시작 후 유지 → 되돌리기). 스티커 모음 1080×1920 그림 · 편집기 · 테마 화면은 screenshots 브랜치 |
| 2026-12-18 | 스티커 다듬기 (커밋 f5e2d5f): 100% 배지 글자 간격 · 축구 스피드 라인 · 칩 그림 색(다크 → 화이트) · 편집 캡처에 캔버스 보이기 | ✅ 시뮬레이터 CI 모두 통과 | Actions 실행 50169598932 — 컴파일 ✅ · 자체 점검 13/13 `SELFTEST PASS` · UI 테스트 A · B · C · D 첫 시도 통과. screenshots 브랜치 `uitest/C-04~06` 에서 캔버스 위 배터리 1% · 헬스 스티커가 오른쪽 위에 얹힌 모습 확인 (날짜 탭의 블랙 `THU, DEC 17` 은 어두운 사진 위라 흐리게 보임 — 사용자가 고른 색 그대로) |
| 2026-12-18 | 종목 스티커 두들 선화 43종 첫 시도 (PR #2, 커밋 0127815) | 컴파일 ✅ · 자체 점검 ❌ · UI 테스트 ✅ | Actions 실행 50191425721 — 자체 점검이 stickerRender 의 `sp.running.finish: mostly filled, not line art` 에서 실패 (체크 칸 채움 6개 > 선 3개). 나머지 점검 통과. UI 테스트 A · B · D 첫 시도 통과, C 는 첫 시도에서 저장 뒤 오늘 칸 확인(`DaycutUITests.swift:192`)이 실패하고 다시 돌린 시도에서 통과. 스크린샷은 자체 점검 실패로 올라가지 않음 |
| 2026-12-18 | **종목 스티커 두들 선화 43종** (PR #2, 커밋 64a3e0c): 글자 · 배경판 · 채움 없는 화이트/블랙 선화 · 종목 대표 13종(기존 `sp.<종목>` id 유지) + 장비 · 소품 30종 · 피니시 깃발 선만으로 · 종목 스티커는 화이트 선으로 시작 | ✅ 시뮬레이터 CI 모두 통과 | Actions 실행 50206716708 (iPhone 17 Pro 시뮬레이터, iOS 26.5, Xcode 26.6) — 컴파일 ✅ · 자체 점검 `SELFTEST PASS` (stickerRender: 두들 30종 이상 · id 중복 없음 · 종목 대표 아이템 · 고른 색 한 가지 선화 · 렌더링에 진한 색 없음 · 종목 스티커 화이트 시작 규칙) · UI 테스트 A · B · C · D 모두 첫 시도 통과 (C: 블랙을 고른 뒤 헬스 스티커가 화이트로 시작). screenshots 브랜치 `sheet-2-sport.png` 에 43종 6열(화이트 · 블랙 번갈아), `uitest/C-05-stamp-sport.png` 에 화이트 선 바벨 · 종목 탭 그리드를 눈으로 확인 |
| 2026-12-18 | 앱 아이콘 AppIcon (PR #3, 커밋 e4966c7) | 미확인 | Actions 실행 50411459757 — 저장소가 비공개라 계정 결제 한도로 작업이 시작되지 않음 (단계 0개). 아이콘 점검(Assets.car · CFBundleIconName) · 홈 화면 캡처 근거 없음 |
| 2026-12-19 | 앱 아이콘 AppIcon (main cb5fb94 + PR #4 커밋 e489d50) | ✅ 시뮬레이터 CI 통과 | Actions 실행 50420664428 — 패키지 빌드 앱에 `Assets.car` · `AppIcon60x60@2x.png` · `AppIcon76x76@2x~ipad.png` 생성, `CFBundleIconName = AppIcon` (UI 테스트용 XcodeGen 앱도 같음). 자체 점검 `SELFTEST PASS`. UI 테스트 A~E 모두 통과 (C 는 첫 시도에서 월간 영상 대기 중 "Timed out while evaluating UI query" → 다시 돌려 통과, E: 시뮬레이터 홈 화면에서 DAYCUT 아이콘 보임). 다시 돌린 테스트(D · E)의 캡처는 screenshots 브랜치에 올라가지 않음 |
| 2026-12-19 | TestFlight 업로드 워크플로 (PR #4) | 미실행 | YAML · plist 구문만 확인. 아카이브 · 자동 서명 · 업로드는 머지 후 수동 실행 결과로 기록 |
| 2026-12-19 | TestFlight 업로드 실행 `50425083630` (main 782ee35, Xcode 26.6) | ❌ 실패 | archive 단계: "Your team has no devices from which to generate a provisioning profile" · iOS App Development 프로파일 없음. 아카이브를 자동 서명(Development)으로 하려던 것이 원인 |
| 2026-12-19 | TestFlight 서명 수정 (서명 없는 아카이브 → 내보내기에서 Apple Distribution 서명, 실패 시 ASC API 임시 인증서 · 프로파일) | 미실행 | YAML 구문 · `ci/asc_signing.py` 를 가짜 API 로 돌려 JWT 서명 · p12 · 정리 호출만 확인. 실제 서명 · 업로드는 머지 후 수동 실행 결과로 기록 |
| 2026-12-19 | TestFlight 업로드 실행 `50427694514` (main 43fdd71, 서명 없는 아카이브) | ✅ 업로드 단계 성공 | 아카이브 · 아카이브 점검 · 자동 서명(Apple Distribution) 내보내기 + 업로드 성공, 대체 수동 서명 단계는 건너뜀. 빌드 `0.1.0 (2)` 를 사용자가 TestFlight 로 iPhone 에 설치해 실기기 테스트 (결과 → 아래 1차 수정) |
| 2026-12-19 | 실기기 1차 수정: 멀티 스탬프 · 자유 이동 · 핀치 크기 · 두 손가락 회전 · 카드/영상/월간 영상 반영(월간 설정 "붙였던 스티커 그대로 표시" 기본 켬, 날짜는 아래 겹) · 마침표 제거 | 미확인 | Linux Swift 6.1.2 로 바뀐 파일 문법(`-parse`) · 모델 파일 컴파일 후 실행(예전 단일 `stamp` → 1개짜리 배열, 스탬프 없던 기록 → 빈 배열, `stamps` 왕복, 크기 범위, 마침표 없음)만 확인. iOS 컴파일 · 자체 점검(multiStampModel · multiStampRender · recap 스탬프) · UI 테스트 C(붙이기 · 끌기 · 핀치 · 회전 · × 삭제 · 재시작 후 유지)는 PR CI 결과로 기록 |
| 2026-12-19 | PR #6 멀티 스탬프 (커밋 2d4c258) | 컴파일 ✅ · 자체 점검 ✅ · UI 테스트 ❌ | Actions 실행 50441492596 — 빌드 · 자체 점검 통과. UI 테스트 C 가 `DaycutUITests.swift:136` 에서 실패 (`stamp.position.topTrailing` not hittable). 실패 캡처(`uitest/C-03-zz-fail.png`)에 공유 시트가 열려 있음: 아래 버튼을 `safeAreaInset` 으로 얹어 고르기 스크롤 칸이 그 밑까지 이어졌고, 직전 `stamp.tone.black` 누르기가 가려진 자리의 [9:16 바로 저장/공유] 를 누름 → 아래 버튼을 고르기 칸 아래로 쌓고, 테스트는 고르기 칸 안에 다 보일 때까지 그 칸만 끈 뒤 누르도록 수정 |
| 2026-12-19 | 카메라 플래시 기본값 끔 (`CameraPicker` 에 `cameraFlashMode = .off`) | 미확인 | Linux Swift 문법(`-parse`)만 확인. 시뮬레이터에는 카메라가 없어 CI 자체 점검 · UI 테스트로는 확인할 수 없음 → iPhone(TestFlight)에서 전면 · 후면 모두 플래시 끔으로 열리고 번개 버튼으로 켜지는지 확인 필요 |
| 2026-12-21 | 새 컷 스탬프 0개로 시작 (`AddCutView` `initialStamps: []`) · 첫 스탬프를 가운데(가로 50% · 세로 42%)에 붙임 · 빈 스탬프 카드 저장 자체 점검(`emptyStampCard`) · UI 테스트 C 에 빈 시작 확인(빈 안내 · 색/위치 비활성 · 저장 켜짐) 추가 | 미확인 | Linux Swift 문법(`-parse`)만 확인. CI 빌드 · 자체 점검 · UI 테스트 결과로 확인 필요. 스탬프 없는 [저장] · [9:16 바로 저장/공유] 실기기 확인은 TestFlight 필요 |
| 2026-12-21 | 내보내기 워터마크 (`FeatureFlags.exportWatermark`, 오른쪽 아래 미니 필름 + `DAYCUT`): 사진 카드 · 영상 카드(스탬프 0개여도) · 월간 영상 컷(인트로 제외)에만. 원본 · 앱 보관 파일 · 편집/상세 미리보기는 그대로 | 미확인 | Linux Swift 문법(`-parse`)만 확인. 자체 점검 `watermark`(자리 · 크기 비율 · 라임/흰 글자 픽셀 · 미리보기 깨끗함 · 인트로 제외 · 끄면 없음)와 photoCard · emptyStampCard · videoCard · recap 의 워터마크 확인은 CI 결과로 기록. 밝은 사진 위 가독성은 실기기(TestFlight)에서 눈으로 확인 필요 |
| — | 실기기 (iPhone) | 미확인 | 카메라 · 실제 사진첩 영상(HEVC/HDR) · 현장 소리가 든 월간 영상 · 사진첩 저장 권한 · Metal 합성 경로는 시뮬레이터(CPU 렌더러)와 다름 → TestFlight 로 확인 필요 |
| 2026-12-17 | 전체 Swift 파일 문법 (40개) | 문법만 통과 | Linux Swift 6.0.3 `swiftc -parse -swift-version 5` — 오류 0. 타입 · iOS API 는 검사하지 못함 |
| 2026-12-17 | Foundation 만 쓰는 모델 파일 (CutDay · WorkoutCategory · WorkoutCut · StampPreset · FeatureFlags · CutRepository) | 컴파일 · 실행 통과 | Linux Swift 6.0.3 으로 컴파일 후 임시 점검 실행: 날짜 키 · 달 이동 · 윤년 · 스탬프 글자(`DAY 12`, `12 / 17`, `01 / 03`, `2026.12.17 THU`) · index.json 저장/다시 읽기 — `MODEL CHECK PASS`. iOS 화면 · AVFoundation 코드는 해당 없음 |

## 확인 방법

| 구분 | 어디서 | 무엇을 |
|---|---|---|
| 컴파일 | GitHub Actions `iOS build check` | 시뮬레이터용 빌드 (서명 없음) |
| 저장 · 영상 | 같은 워크플로의 자체 점검 (`-runSelfTest YES`) | 날짜 · 스탬프 글자 · 스티커 그림(위치 · 색 · 테두리) · 테마 대비/저장 · 사진 저장/다시 열기/바꾸기/삭제 · 영상 1~3초 트림(회전) · 깨진 파일 보호 · 스탬프 위치(픽셀) · 9:16 사진/영상 카드 · 월간 영상 길이/꽉 채움/오버레이 방향 · 무음 |
| 화면 · 사용 흐름 | 같은 워크플로의 UI 테스트 + `screenshots` 브랜치 | 홈 · 달 이동 · 기록 추가 · 사진첩에서 고르기 · 스탬프 편집(5탭) · 테마 바꾸기 · 유지 · 저장 · 재시작 · 월간 영상 만들기 · 스탬프 바꾸기 · 삭제 |
| 실기기 | iPhone (TestFlight) 또는 iPad Swift Playgrounds | ColorPicker 직접 고르기 · 카메라 촬영 · 실제 사진첩 영상(HEVC/HDR) 트림 · 현장 소리가 든 월간 영상 · 사진첩 저장 권한 · 인스타 공유 |

자체 점검이 다루지 못하는 것: 소리가 든 영상의 "원본 현장 소리" 합성(점검용 영상은 무음), 사진첩 저장 · 공유 시트(권한 창), 카메라.
