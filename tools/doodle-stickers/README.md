# 스티커 탭 두들 (기분 · 효과 · 데코 60종 + 블롭 표정 23종)

오리지널 좌표 벡터로 새로 그린 손그림 두들. 외부 이미지를 복제하거나 따라 그리지 않는다.

- `design.py` — 그림 원본 (140 단위로 그리고 100×100 · 같은 여백 · 같은 선 두께로 맞춤). 선 · 도형 도우미는 `../sport-stickers/design.py` 를 그대로 쓴다.
  - `line` 스탬프 색 선 · `fill` 스탬프 색 작은 채움 · `accent` 고정 포인트 색 채움 · `detail` / `dfill` 채움 위 안쪽 디테일(눈 · 입 · 주름)의 고정 진한 색(`DETAIL`)
  - 기분 · 효과 · 데코 모두 `FL(경로, 색)` = 포인트 색 채움 + 스탬프 색 테두리. 채움 위 디테일은 `inner([...])` 로 감싸 고정 진한 색으로 (흰 잉크여도 밝은 채움 위에서 보이게)
  - 스탬프 색을 바꾸면 테두리 · 채움 밖 선만 바뀐다. `bangs`(!!!) · `questions`(???) 는 효과 묶음과 겹쳐 편집기 목록에서 숨긴 예전 선 그림 (`DoodleSticker.isListed`)
- 블롭 표정(`blob*`, 묶음 `blob`): 실루엣 6종(`_SHAPES`)을 돌려 쓰는 외곽선 없는 단색 덩어리(`body`) + 굵은 차콜 손그림 표정(`D` · `DF`, `LINE_BLOB`). 스탬프 색을 전혀 쓰지 않는다 (색 · 표정 고정)
- `generate_swift.py` — `DAYCUT.swiftpm/Services/Story/DoodleStickerArt.swift` 생성
- `preview.py` — 어두운/밝은 바탕 콘택트 시트 SVG (`ONLY=smile,fxBoom` 으로 일부만)

```sh
python3 -I tools/doodle-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/DoodleStickerArt.swift
SHELF=mood,effect,deco python3 -I tools/doodle-stickers/preview.py /tmp/doodles.svg 8   # docs/stickers/doodle-contact-sheet.png (1440×2880)
SHELF=blob python3 -I tools/doodle-stickers/preview.py /tmp/blobs.svg 6                # docs/stickers/blob-contact-sheet.png (1080×1440)
```

case 이름(= rawValue, 프리셋 id `st.<이름>`)은 저장 파일에 들어가므로 바꾸지 않는다. 새 두들은 `_RAW` 와 `Models/DoodleSticker.swift` 에 같이 추가한다.
