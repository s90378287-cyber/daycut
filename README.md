# DAYCUT 화면 캡처

- 커밋: [`643623a`](https://github.com/s90378287-cyber/daycut/commit/643623a3fdbb12d9a5c71596c8c875f2200e0539) (claude/release-1-5)
- 기기: iPhone 17 Pro (iOS-26-5) 시뮬레이터 (GitHub Actions)
- 시각: 2027-01-03 01:28 (한국 시간)

## 화면 (빈 상태)

실제 SwiftUI 실행 화면이에요. 가짜 기록 없이 비어 있는 상태로 캡처해요. 5~8 은 시스템 언어를 영어로 켠 같은 화면이에요.

| 홈 (빈 상태) | 기록 추가 | 월간 결산 (빈 상태) |
|---|---|---|
| <img src="1-home.png" width="260"> | <img src="2-add-cut.png" width="260"> | <img src="3-recap.png" width="260"> |

| 테마 · 언어 | Home (English) | Add cut (English) |
|---|---|---|
| <img src="4-theme.png" width="260"> | <img src="5-home-en.png" width="260"> | <img src="6-add-cut-en.png" width="260"> |

| Recap (English) | Theme · Language (English) | 설정 · 오늘의 컷 알림 |
|---|---|---|
| <img src="7-recap-en.png" width="260"> | <img src="8-theme-en.png" width="260"> | <img src="9-settings.png" width="260"> |

| Settings (English) |
|---|
| <img src="10-settings-en.png" width="260"> |

## 스티커 · 스탬프 그림 (1080×1920 원본)

자체 점검이 `StampRenderer` 로 그린 그대로예요. 화이트 · 블랙을 번갈아 그렸어요.

| 그래픽 · 날짜 스티커 | 종목 스티커 | 한글 · ENGLISH · 날짜 글자 |
|---|---|---|
| <img src="sheet-1-graphic.png" width="260"> | <img src="sheet-2-sport.png" width="260"> | <img src="sheet-3-text.png" width="260"> |

## 프레임 스탬프 (밝은 · 어두운 화면, 1080×1920 원본)

자체 점검이 그린 예시 화면 위 프레임 3종이에요. 배경은 점검용 그림이고, 운동 데이터(TIME · CALORIES · BPM)가 있는 칸은 예시 값이에요.

| 에디토리얼 · 밝은 화면 · 블랙 | 에디토리얼 · 밝은 화면 | 에디토리얼 · 어두운 화면 |
|---|---|---|
| <img src="frame-editorial-bright-black.png" width="260"> | <img src="frame-editorial-bright.png" width="260"> | <img src="frame-editorial-dark.png" width="260"> |

| 에디토리얼 · 예시 운동 데이터 | 레트로 필름 · 밝은 화면 · 블랙 | 레트로 필름 · 밝은 화면 |
|---|---|---|
| <img src="frame-editorial-sample-metrics.png" width="260"> | <img src="frame-retroFilm-bright-black.png" width="260"> | <img src="frame-retroFilm-bright.png" width="260"> |

| 레트로 필름 · 어두운 화면 | 스포츠 데이터 · 밝은 화면 · 블랙 | 스포츠 데이터 · 밝은 화면 |
|---|---|---|
| <img src="frame-retroFilm-dark.png" width="260"> | <img src="frame-sportsData-bright-black.png" width="260"> | <img src="frame-sportsData-bright.png" width="260"> |

| 스포츠 데이터 · 어두운 화면 | 스포츠 데이터 · 예시 운동 데이터 |
|---|---|
| <img src="frame-sportsData-dark.png" width="260"> | <img src="frame-sportsData-sample-metrics.png" width="260"> |

## 자체 점검

```
[selftest] dates ok
[selftest] stamps ok
[selftest] multiStampModel ok
[selftest] trim ok
[selftest] stampRender ok
[selftest] exported sheet-1-graphic.png
[selftest] exported sheet-5-doodles.png
[selftest] exported sheet-6-blobs.png
[selftest] exported sheet-2-sport.png
[selftest] exported sheet-3-text.png
[selftest] exported sheet-4-colors.png
[selftest] stickerRender ok
[selftest] multiStampRender ok
[selftest] watermark ok
[selftest] stampColors ok
[selftest] stampCustomText ok
[selftest] stampPins ok
[selftest] doodleStickers ok
[selftest] theme ok
[selftest] exported recap-intro.png
[selftest] recapPeriod ok
[selftest] localization ok
[selftest] exported frame-editorial-dark.png
[selftest] exported frame-editorial-bright.png
[selftest] exported frame-editorial-bright-black.png
[selftest] exported frame-sportsData-dark.png
[selftest] exported frame-sportsData-bright.png
[selftest] exported frame-sportsData-bright-black.png
[selftest] exported frame-retroFilm-dark.png
[selftest] exported frame-retroFilm-bright.png
[selftest] exported frame-retroFilm-bright-black.png
[selftest] exported frame-editorial-sample-metrics.png
[selftest] exported frame-sportsData-sample-metrics.png
[selftest] frameStamps ok
[selftest] exported metrics-stamps.png
[selftest] metricsStamps ok
[selftest] exported memo-stamps.png
[selftest] memoStamps ok
[selftest] habits ok
[selftest] widget ok
[selftest] health ok
[selftest] framing ok
[selftest] photo ok
[selftest] video clips 2.00s, 3.00s
[selftest] video ok
[selftest] corrupt ok
[selftest] stampUpdate ok
[selftest] cutCategory ok
[selftest] framedPhoto ok
[selftest] framed video 2.00s (180.0, 320.0)
[selftest] framedVideo ok
[selftest] cutExtras ok
[selftest] photoCard ok
[selftest] emptyStampCard ok
[selftest] videoCard ok
[selftest] recap 6.10s, cut-only 5.50s
[selftest] recap ok
SELFTEST PASS
```

## 자동 사용 테스트: ✅ 통과

앱을 사람처럼 조작해요: 홈 → 달 이동 → 기록 추가 → 사진첩에서 고르기 → 스탬프 편집(스티커 · 종목 · 날짜 · 한글 · ENGLISH) → 저장 → 앱 재시작 → 월간 영상 만들기 → 상세 → 삭제, 그리고 테마 바꾸기(라이트 · 코랄) → 재시작 후 유지 → 되돌리기, 영어 시스템에서 영어 화면 → 앱 안 언어를 한국어로 → 재시작 후 유지 → 시스템으로 되돌리기, 마지막으로 시뮬레이터 홈 화면에서 앱 아이콘 확인.
사진첩의 사진은 CI 가 넣은 홈 화면 캡처예요. 테스트가 만든 기록은 마지막에 지워요.

| A-01 홈 | A-02 지난달 | B-01 기록 추가 · 종목 선택 | B-02 위젯 주소 daycut://add → 기록 추가 |
|---|---|---|---|
| <img src="uitest/A-01-home.png" width="260"> | <img src="uitest/A-02-home-previous-month.png" width="260"> | <img src="uitest/B-01-add-cut-empty.png" width="260"> | <img src="uitest/B-02-deeplink-add.png" width="260"> |

| C1-01 사진 고르기 | C1-02 사진 고른 뒤 | C1-03 add-cut-framed | C1-04 add-cut-framed-again |
|---|---|---|---|
| <img src="uitest/C1-01-photo-picker.png" width="260"> | <img src="uitest/C1-02-add-cut-picked.png" width="260"> | <img src="uitest/C1-03-add-cut-framed.png" width="260"> | <img src="uitest/C1-04-add-cut-framed-again.png" width="260"> |

| C1-05 stamp-start-empty | C1-06 stamp-custom-pin | C1-07 stamp-moved | C1-08 stamp-memo |
|---|---|---|---|
| <img src="uitest/C1-05-stamp-start-empty.png" width="260"> | <img src="uitest/C1-06-stamp-custom-pin.png" width="260"> | <img src="uitest/C1-07-stamp-moved.png" width="260"> | <img src="uitest/C1-08-stamp-memo.png" width="260"> |

| C1-09 저장 후 홈 | C1-10 앱 재시작 후 | C1-11 한 줄 메모 쓰기 | C1-12 상세 |
|---|---|---|---|
| <img src="uitest/C1-09-home-saved.png" width="260"> | <img src="uitest/C1-10-home-after-relaunch.png" width="260"> | <img src="uitest/C1-11-detail-memo-edit.png" width="260"> | <img src="uitest/C1-12-detail.png" width="260"> |

| C1-13 detail-category-sheet | C1-14 detail-category-changed | C1-15 삭제 후 | C2-01 사진 고르기 |
|---|---|---|---|
| <img src="uitest/C1-13-detail-category-sheet.png" width="260"> | <img src="uitest/C1-14-detail-category-changed.png" width="260"> | <img src="uitest/C1-15-home-deleted.png" width="260"> | <img src="uitest/C2-01-photo-picker.png" width="260"> |

| C2-02 사진 고른 뒤 | C2-03 stamp-start-empty | C2-04 stamp-metrics-empty | C2-05 stamp-empty |
|---|---|---|---|
| <img src="uitest/C2-02-add-cut-picked.png" width="260"> | <img src="uitest/C2-03-stamp-start-empty.png" width="260"> | <img src="uitest/C2-04-stamp-metrics-empty.png" width="260"> | <img src="uitest/C2-05-stamp-empty.png" width="260"> |

| C2-06 stamp-leave-confirm | C2-07 스탬프 편집 (한글) | C2-08 스티커 탭 | C2-09 stamp-sticker-deco |
|---|---|---|---|
| <img src="uitest/C2-06-stamp-leave-confirm.png" width="260"> | <img src="uitest/C2-07-stamp-editor.png" width="260"> | <img src="uitest/C2-08-stamp-sticker.png" width="260"> | <img src="uitest/C2-09-stamp-sticker-deco.png" width="260"> |

| C2-10 stamp-sticker-blob | C2-11 stamp-phrase | C2-12 stamp-color-lime | C2-13 날짜 탭 |
|---|---|---|---|
| <img src="uitest/C2-10-stamp-sticker-blob.png" width="260"> | <img src="uitest/C2-11-stamp-phrase.png" width="260"> | <img src="uitest/C2-12-stamp-color-lime.png" width="260"> | <img src="uitest/C2-13-stamp-date.png" width="260"> |

| C2-14 ENGLISH 탭 | C2-15 프레임 · 에디토리얼 | C2-16 프레임 · 스포츠 데이터 | C2-17 프레임 · 레트로 필름 |
|---|---|---|---|
| <img src="uitest/C2-14-stamp-english.png" width="260"> | <img src="uitest/C2-15-stamp-frame-editorial.png" width="260"> | <img src="uitest/C2-16-stamp-frame-sportsData.png" width="260"> | <img src="uitest/C2-17-stamp-frame-retroFilm.png" width="260"> |

| C2-18 home-not-saved | C3-01 사진 고르기 | C3-02 사진 고른 뒤 | C3-03 월간 결산 옵션 |
|---|---|---|---|
| <img src="uitest/C2-18-home-not-saved.png" width="260"> | <img src="uitest/C3-01-photo-picker.png" width="260"> | <img src="uitest/C3-02-add-cut-picked.png" width="260"> | <img src="uitest/C3-03-recap-options.png" width="260"> |

| C3-04 월간 영상 완성 | C3-05 삭제 후 | D-01 테마 시트 | D-02 바뀐 테마 홈 |
|---|---|---|---|
| <img src="uitest/C3-04-recap-made.png" width="260"> | <img src="uitest/C3-05-home-deleted.png" width="260"> | <img src="uitest/D-01-theme-sheet.png" width="260"> | <img src="uitest/D-02-home-themed.png" width="260"> |

| D-03 테마 유지 (재시작) | D-04 기본 테마로 | E-01 홈 화면 앱 아이콘 | F-01 영어 홈 |
|---|---|---|---|
| <img src="uitest/D-03-home-themed-relaunch.png" width="260"> | <img src="uitest/D-04-theme-reset.png" width="260"> | <img src="uitest/E-01-springboard.png" width="260"> | <img src="uitest/F-01-en-home.png" width="260"> |

| F-02 영어 기록 추가 | F-03 영어 테마 · 언어 | F-04 한국어로 바꾼 홈 | F-05 한국어 유지 (재시작) |
|---|---|---|---|
| <img src="uitest/F-02-en-add-cut.png" width="260"> | <img src="uitest/F-03-en-theme.png" width="260"> | <img src="uitest/F-04-en-home-korean.png" width="260"> | <img src="uitest/F-05-en-home-korean-relaunch.png" width="260"> |

| F-06 시스템(영어)으로 되돌림 | G-01 설정 시트 | G-02 알림 권한 묻기 | G-03 권한 거부 안내 |
|---|---|---|---|
| <img src="uitest/F-06-en-home-system.png" width="260"> | <img src="uitest/G-01-settings.png" width="260"> | <img src="uitest/G-02-settings-permission.png" width="260"> | <img src="uitest/G-03-settings-denied.png" width="260"> |

| H-01 자동 리캡 (기본 꺼짐) | H-02 자동 리캡 권한 거부 안내 | H-03 주간 리캡 화면 |
|---|---|---|
| <img src="uitest/H-01-auto-recap-off.png" width="260"> | <img src="uitest/H-02-auto-recap-denied.png" width="260"> | <img src="uitest/H-03-weekly-recap.png" width="260"> |

