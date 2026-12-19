# DAYCUT (데이컷)

**RECORD DAILY. RELIVE MONTHLY.**

매일 운동한 순간을 사진 1장이나 1~3초 짧은 영상으로 남기고, 한 달의 기록을 세로(9:16) 숏폼 영상으로 완성해 주는 운동 라이프로그 iOS 앱.

- 운동량 · 칼로리 · 무게를 입력하지 않는다. "오늘 운동하러 갔다"는 순간 자체를 10초 안에 남긴다.
- 회원가입 · 서버 없이 기기 안에 저장한다.
- 내장 BGM 없음 — 월간 영상은 `원본 현장 소리` / `무음` 중에서 고른다.

## 진행 상황 (MVP 1.0)

| 단계 | 내용 | 상태 |
|---|---|---|
| 1 | Swift Playgrounds 패키지 · `ci/project.yml` · GitHub Actions(`macos-26-intel`) | 시뮬레이터 CI 통과 (실행 50098883871) · 실기기 미확인 |
| 2 | 데이터 모델(`WorkoutCut`, `StampPreset`, `WorkoutCategory`) · 로컬 저장소 | 시뮬레이터 CI 통과 (실행 50098883871) · 실기기 미확인 |
| 3 | 홈 월간 캘린더 · 기록 추가(사진/영상 고르기, 1~3초 트림, 종목) · 상세/삭제 | 시뮬레이터 CI 통과 (실행 50098883871) · 실기기 미확인 |
| 4 | 한글 · 영어 미니멀 · 날짜 스탬프 편집기(종류 · 화이트/블랙 · 네 모서리) · 9:16 단일 컷 사진/영상 저장·공유 | 시뮬레이터 CI 통과 (실행 50098883871) · 실기기 미확인 |
| 5 | AVFoundation 월간 9:16(1080×1920) 결산 영상 · 인트로 · 날짜 스탬프 · 컷/크로스디졸브 · 현장 소리/무음 · 사진첩 저장 · SNS 공유 | 시뮬레이터 CI 통과 (실행 50098883871) · 실기기 미확인 |
| 6 | 스티커(그래픽 · 종목 13종 · 한글/영문 날짜) · 모던 글자 스탬프 · 편집기 5탭 · 앱 테마(다크/라이트 · 포인트 색) | 시뮬레이터 CI 통과 (실행 50159925178 · 50169598932) · 실기기 미확인 |
| 7 | 실기기(TestFlight 0.1.0 (2)) 1차 수정: 스탬프 여러 개 붙이기 · 끌어 옮기기 · 두 손가락 크기/회전 · 카드 · 영상 · 월간 영상에 같은 배치 · 스티커 끝 마침표 제거 | 시뮬레이터 CI 결과 대기 · 실기기 미확인 |

컴파일 · 시뮬레이터 확인 결과는 [`docs/VERIFICATION.md`](docs/VERIFICATION.md), 화면 캡처는 `screenshots` 브랜치에 있다.

## TestFlight 업로드 (수동)

`main` 에서 GitHub **Actions → TestFlight upload → Run workflow** 를 누르면 (`.github/workflows/testflight.yml`)
`ci/project.yml` 의 `DAYCUT` 스킴(앱만)을 Release 로 아카이브하고 App Store Connect 에 바로 올린다.

- 서명: 아카이브는 서명 없이 만들고(등록 기기 · Development 프로파일 불필요), 내보내기에서 저장소 Secrets `ASC_KEY_ID` · `ASC_ISSUER_ID` · `ASC_KEY_P8` (App Store Connect API 키, Admin) 로 Apple Distribution 자동 서명, 팀 `93KA7V67F7`
- 자동 서명이 거절되면 `ci/asc_signing.py` 가 API 로 임시 배포 인증서(`IOS_DISTRIBUTION`) · App Store 프로파일(`IOS_APP_STORE`, 이름 `DAYCUT CI <실행 ID>`)을 만들어 수동 서명하고, 끝나면 둘 다 지운다. 팀의 배포 인증서가 한도(보통 3개)면 만들 수 없으니 안 쓰는 것을 정리한다
- 버전: 입력 `marketing_version` (기본 `0.1.0`), 빌드 번호 = 워크플로 실행 번호
- 업로드 전 아카이브 안 `Assets.car` · `AppIcon60x60@2x.png` · `CFBundleIconName = AppIcon` 을 확인한다
- PR · push 로는 실행되지 않는다. 비공개 저장소에서는 Actions 사용 한도(결제)가 필요하다.

## 폴더

- `DAYCUT.swiftpm/` — 앱 (iPad Swift Playgrounds · Mac Xcode 로 연다)
- `ci/` — GitHub Actions 전용 Xcode 프로젝트 설정(XcodeGen)과 UI 테스트
- `docs/DAYCUT-개발지침.md` — 기획 · 화면 · 기술 방침 원본
- `docs/DAYCUT-스티커-테마-지침.md` — 스티커 · 앱 테마 개선 지침 원본
- `docs/DAYCUT-AppIcon-지침.md` · `docs/DAYCUT-AppIcon-1024.png` — 앱 아이콘(D3-a 꽉찬형) 지침과 원본 1024px. 앱에서는 `DAYCUT.swiftpm/Resources/Assets.xcassets/AppIcon.appiconset` 을 쓴다
