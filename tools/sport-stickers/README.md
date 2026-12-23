# 종목 두들 스티커 그림 도구

종목 스티커(`sp.*`) 50종의 선화 원본. 앱 빌드에는 쓰이지 않는다 (Python 3 만 있으면 된다).

| 파일 | 하는 일 |
|---|---|
| `design.py` | 그림 원본. 140×140 단위(위가 y = 0), 요소 = `("line", 경로, 두께, 점선)` 또는 `("fill", 경로)` |
| `generate_swift.py` | `design.py` → `DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` (자동 생성 파일) |
| `preview.py` | 화이트 선(어두운 사진 · 잔디 · 클레이 · 실내) · 블랙 선(밝은 · 실내) 미리보기 SVG |

```sh
python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
python3 -I tools/sport-stickers/preview.py /tmp/sport-preview.svg 2   # 한 줄에 2종씩, 브라우저로 연다
```

규칙
- 한 가지 색 선화만 그린다. 색은 앱이 화이트(기본) · 블랙 선으로 정한다. 글자 · 배경판 · 색 채움 금지
  (축구공 무늬 · 체크 깃발처럼 꼭 필요한 작은 면만 `fill`).
- 선 두께는 기본 5, 잔선(스트링 · 그물 · 심)은 3.5. 끝 · 이음은 둥글게 (앱이 `.round` 로 그린다).
- 선이 140×140 밖으로 나가지 않게 한다 (테두리 여백이 없어서 칩 그림에서 잘린다).
- `DESIGNS` 의 이름은 `Models/SportDoodle.swift` 의 case 이름과 같아야 한다. 새 아이템은 두 곳에 함께 추가한다.
- 프리셋 id(`sp.<SportDoodle rawValue>`)는 저장된 컷이 쓰므로 바꾸지 않는다.
