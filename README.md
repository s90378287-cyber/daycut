# DAYCUT (데이컷)

**RECORD DAILY. RELIVE MONTHLY.**

매일 운동한 순간을 사진 1장이나 1~3초 짧은 영상으로 남기고, 한 달의 기록을 세로(9:16) 숏폼 영상으로 완성해 주는 운동 라이프로그 iOS 앱.

- 운동량 · 칼로리 · 무게를 입력하지 않는다. "오늘 운동하러 갔다"는 순간 자체를 10초 안에 남긴다.
- 회원가입 · 서버 없이 기기 안에 저장한다.
- 내장 BGM 없음 — 월간 영상은 `원본 현장 소리` / `무음` 중에서 고른다.

## 진행 상황 (MVP 1.0)

| 단계 | 내용 | 상태 |
|---|---|---|
| 1 | Swift Playgrounds 패키지 · `ci/project.yml` · GitHub Actions(`macos-26-intel`) | 코드 작성 |
| 2 | 데이터 모델(`WorkoutCut`, `StampPreset`, `WorkoutCategory`) · 로컬 저장소 | 코드 작성 |
| 3 | 홈 월간 캘린더 · 기록 추가(사진/영상 고르기, 1~3초 트림, 종목) · 상세/삭제 | 코드 작성 |
| 4 | 한글 · 영어 미니멀 스탬프 편집기 · 9:16 단일 컷 저장/공유 | 준비 중 |
| 5 | AVFoundation 월간 9:16 결산 영상 · 현장 소리/무음 · 내보내기 | 준비 중 |

컴파일 · 시뮬레이터 확인 결과는 [`docs/VERIFICATION.md`](docs/VERIFICATION.md), 화면 캡처는 `screenshots` 브랜치에 있다.

## 폴더

- `DAYCUT.swiftpm/` — 앱 (iPad Swift Playgrounds · Mac Xcode 로 연다)
- `ci/` — GitHub Actions 전용 Xcode 프로젝트 설정(XcodeGen)과 UI 테스트
- `docs/DAYCUT-개발지침.md` — 기획 · 화면 · 기술 방침 원본
