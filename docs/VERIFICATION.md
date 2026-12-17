# 검증 기록

근거 없는 "빌드 성공 · 동작 확인"은 쓰지 않는다. 컴파일 · 시뮬레이터 결과는 GitHub Actions 실행 번호, 실기기 결과는 사용자가 확인한 날짜와 기기를 적는다.

| 날짜 | 항목 | 결과 | 근거 |
|---|---|---|---|
| 2026-12-17 | 1~3단계 첫 코드 (패키지 · 모델 · 저장소 · 홈 캘린더 · 기록 추가 · 상세) | 미확인 | 첫 Actions 실행(PR #1)은 계정 결제 한도로 작업이 시작되지 않음 — 컴파일 근거 없음 |
| 2026-12-17 | 1~5단계 전체 코드 iOS 시뮬레이터용 컴파일 (커밋 9acf91b) | ✅ 통과 | Actions 실행 50068232994 (2번째 시도) — "Build for iOS Simulator" · "Confirm app was produced" 성공 |
| 2026-12-17 | 자체 점검 (같은 실행) | ❌ 9:16 영상 카드에서 멈춤 | 통과: dates · stamps · trim · stampRender · photo · video(2.00s, 3.00s) · corrupt · stampUpdate · photoCard. videoCard 는 내보내기 길이 · 크기 점검은 지났고, 점검 도구의 장면 읽기(AVAssetImageGenerator, 오차 0)가 -12780 으로 실패. recap 과 UI 테스트는 실행 안 됨 |
| 2026-12-17 | 날짜만 스탬프 추가 + 점검 도구 수정 (커밋 e8f52c7) 컴파일 | ✅ 통과 · 자체 점검 ❌ | Actions 실행 50073222944 — 컴파일 성공. 자체 점검은 같은 9개 통과 후 videoCard 에서 같은 -12780. 장면 읽기 대체 경로 메시지가 없어 장면 읽기가 원인이 아님을 확인 → 다음 실행에서 단계 이름을 남기도록 수정 |
| 2026-12-17 | 컴파일 · 자체 점검 · UI 테스트 (커밋 d262754) | 컴파일 ✅ · 자체 점검 11/13 · UI 테스트 2/3 | Actions 실행 50076785151 — 자체 점검 videoCard · recap 이 `insert video 0: AVFoundationErrorDomain -11800 <- -12780` 로 실패 (트랙의 asset 이 먼저 풀림 → asset 을 함께 들도록 수정). UI 테스트 A(빈 홈 · 달 이동) · B(기록 추가 화면) 통과, C 는 사진 고르기 화면(사진은 보임)에서 사진 칸을 찾지 못함 → 위치로 누르는 대체 경로 추가. 화면 캡처 3장 · UI 캡처는 screenshots 브랜치 |
| 2026-12-17 | 컴파일 · 자체 점검 · UI 테스트 (커밋 811881c) | 컴파일 ✅ · 자체 점검 멈춤 · UI 테스트 2/3 | Actions 실행 50085695631 — 타임라인 넣기는 통과, 영상 내보내기 중 앱이 끝남(자체 점검 videoCard 에서 출력 끊김, UI 테스트 C 는 월간 영상 만들기에서 앱 연결 끊김). UI 테스트 C 는 사진 고르기 → 스탬프(날짜만 칩 `2026.12.17 THU` 아이콘 없음 확인) → 저장(1 CUT) → 앱 재시작까지 통과. 기본 합성기 + CoreAnimationTool 대신 Core Image 합성기로 교체 |
| 2026-12-17 | **1~5단계 전체 + 날짜만 스탬프** (커밋 9cc9c99) | ✅ 시뮬레이터 CI 모두 통과 | Actions 실행 50098883871 (iPhone 17 Pro 시뮬레이터, iOS 26.5, Xcode 26.6) — 컴파일 ✅ · 자체 점검 13/13 `SELFTEST PASS` (videoCard ok, recap 6.10s · 컷만 5.50s) · UI 테스트 A · B · C 모두 첫 시도 통과 (C: 사진 고르기 → 스탬프 NO ZERO DAY · 블랙 · 오른쪽 위 → 날짜만 칩 오늘 날짜 확인 → 저장 → 재시작 → 월간 영상 만들기 → 상세에서 스탬프 유지 확인 → 삭제). 화면 캡처는 screenshots 브랜치 |
| — | 실기기 (iPhone) | 미확인 | 카메라 · 실제 사진첩 영상(HEVC/HDR) · 현장 소리가 든 월간 영상 · 사진첩 저장 권한 · Metal 합성 경로는 시뮬레이터(CPU 렌더러)와 다름 → TestFlight 로 확인 필요 |
| 2026-12-17 | 전체 Swift 파일 문법 (40개) | 문법만 통과 | Linux Swift 6.0.3 `swiftc -parse -swift-version 5` — 오류 0. 타입 · iOS API 는 검사하지 못함 |
| 2026-12-17 | Foundation 만 쓰는 모델 파일 (CutDay · WorkoutCategory · WorkoutCut · StampPreset · FeatureFlags · CutRepository) | 컴파일 · 실행 통과 | Linux Swift 6.0.3 으로 컴파일 후 임시 점검 실행: 날짜 키 · 달 이동 · 윤년 · 스탬프 글자(`DAY 12`, `12 / 17`, `01 / 03`, `2026.12.17 THU`) · index.json 저장/다시 읽기 — `MODEL CHECK PASS`. iOS 화면 · AVFoundation 코드는 해당 없음 |
| 2026-12-17 | 스티커 · 앱 테마 개편 (그래픽 10 · 종목 12 · 날짜 3 · 텍스트 스탬프 다듬기 · 테마 다크/라이트 + 포인트 5종 + 사용자 색) 전체 Swift 파일 문법 (46개) | 문법만 통과 | Linux Swift 6.0.3 `swiftc -parse -swift-version 5` — 오류 0. UIKit · SwiftUI 코드(스티커 그림 · 테마 화면)는 컴파일하지 못함 → Actions 결과로 확인 |
| 2026-12-17 | 같은 개편의 Foundation 코드 (CutDay · WorkoutCategory · StampPreset · AppTheme · ThemeStore) | 컴파일 · 실행 통과 | Linux Swift 6.0.3 으로 컴파일 후 임시 점검 실행: 날짜 스티커 글자(`12월 18일`, `DEC 18`, `FRI, DEC 18`), 프리셋 id 중복 없음 · 종목 12 · 그래픽 10, 고른 종목 스티커 맨 앞, 테마 10가지(다크/라이트 × 5색) 버튼 글자 대비 7.38~16.91 · 바탕 위 포인트 3.05~16.91, 남색 사용자 색 → 흰 글자, UserDefaults 저장/다시 읽기 — `MODEL CHECK PASS` |
| — | 같은 개편 iOS 시뮬레이터 컴파일 · 자체 점검(stickerRender · theme) · UI 테스트 C(스티커 탭) · D(테마) | 미확인 | Actions 실행 결과를 받으면 기록 |

## 확인 방법

| 구분 | 어디서 | 무엇을 |
|---|---|---|
| 컴파일 | GitHub Actions `iOS build check` | 시뮬레이터용 빌드 (서명 없음) |
| 저장 · 영상 | 같은 워크플로의 자체 점검 (`-runSelfTest YES`) | 날짜 · 스탬프 글자 · 사진 저장/다시 열기/바꾸기/삭제 · 영상 1~3초 트림(회전) · 깨진 파일 보호 · 스탬프 위치(픽셀) · 9:16 사진/영상 카드 · 월간 영상 길이/꽉 채움/오버레이 방향 · 무음 |
| 화면 · 사용 흐름 | 같은 워크플로의 UI 테스트 + `screenshots` 브랜치 | 홈 · 달 이동 · 기록 추가 · 사진첩에서 고르기 · 스탬프 편집(날짜 · 그래픽 · 종목 스티커) · 저장 · 재시작 · 월간 영상 만들기 · 스탬프 바꾸기 · 삭제 · 앱 테마(라이트 · 코랄 → 주요 버튼 화면 색 확인 → 재시작 유지 → 되돌리기) |
| 스티커 그림 | 자체 점검이 그린 `daycut-stickers.png` · `daycut-stamp-cards.png` (`screenshots` 브랜치) | 그래픽 · 종목 스티커 모양 · 다이컷 테두리 · 9:16 카드 위 배치 |
| 실기기 | iPhone (TestFlight) 또는 iPad Swift Playgrounds | 카메라 촬영 · 실제 사진첩 영상(HEVC/HDR) 트림 · 현장 소리가 든 월간 영상 · 사진첩 저장 권한 · 인스타 공유 |

자체 점검이 다루지 못하는 것: 소리가 든 영상의 "원본 현장 소리" 합성(점검용 영상은 무음), 사진첩 저장 · 공유 시트(권한 창), 카메라.
