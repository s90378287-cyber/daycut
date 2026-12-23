# 종목 스티커 그림 도구

종목 스티커(`sp.*`) 74종의 원본: **운동 소품 · 장비 손그림 두들** (사람 · 인물 그림 없음). 앱 빌드에는 쓰이지 않는다 (Python 3 만 있으면 된다).

| 파일 | 하는 일 |
|---|---|
| `design.py` | 그림 원본. 140×140 단위(위가 y = 0)로 그리고, `normalized` 가 모두 100×100 · 같은 여백 · 같은 선 두께로 맞춘다. 요소 = `("line", 경로, 두께, 점선)` 또는 `("fill", 경로)` |
| `generate_swift.py` | `DESIGNS` → `DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` (자동 생성 파일) |
| `preview.py` | 콘택트 시트 SVG (위: 어두운 바탕 + 화이트 선 / 아래: 밝은 바탕 + 블랙 선) |

```sh
python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
python3 -I tools/sport-stickers/preview.py /tmp/sport-sheet.svg 8   # 한 줄에 8개, 브라우저로 열거나 캡처
```

규칙
- 한 가지 색 펜선 두들만 그린다. 색은 앱이 고른다. 글자 · 배경판 · 사람(인물) 그림 금지,
  면(`fill`)은 축구공 무늬처럼 꼭 필요한 작은 것만. 속이 빈 아웃라인 위주.
- 선 두께는 하나(`LINE` = 2, 100 단위), 끝 · 이음은 둥글게 (앱이 `.round` 로 그린다).
- 모든 그림은 100×100 안 가운데, 여백 6 으로 맞춘다 (`normalized`).
- `DESIGNS` 의 이름은 `Models/SportDoodle.swift` 의 case 이름과 같아야 한다. 새 아이템은 두 곳에 함께 추가한다.
- 프리셋 id(`sp.<SportDoodle rawValue>`)는 저장된 컷이 쓰므로 바꾸지 않는다.
- 외부 이미지를 베끼거나 따라 그리지 않는다 (좌표로 직접 만든 오리지널 벡터).
