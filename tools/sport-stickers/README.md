# 종목 스티커 그림 도구

종목 스티커(`sp.*`) 13종의 벡터 그림 원본. 앱 빌드에는 쓰이지 않는다 (Python 3 만 있으면 된다).

| 파일 | 하는 일 |
|---|---|
| `design.py` | 그림 원본. 140×140 단위(위가 y = 0), 요소 = (SVG 경로, 채우기, 선, 선 두께, 점선) |
| `generate_swift.py` | `design.py` → `DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` (자동 생성 파일) |
| `preview.py` | 배경 5종(어두운 사진 · 밝은 · 잔디 · 클레이 코트 · 실내) 위에 다이컷 테두리까지 그린 미리보기 SVG |

```sh
python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
python3 -I tools/sport-stickers/preview.py /tmp/sport-preview.svg   # 브라우저로 연다
```

규칙
- 스티커 그림 안에 글자를 넣지 않는다 (종목 이름은 편집 화면 타일 아래 작은 라벨로만).
- 원형 배지 · 바탕 판 없이 오브젝트 실루엣 그대로 둔다. 다이컷 테두리(오프화이트 #FAF9F6)는 앱이 그린다.
- 프리셋 id(`sp.<WorkoutCategory rawValue>`)와 종목 목록은 바꾸지 않는다.
- 색을 바꾸면 `App/DebugSelfTestStory.swift` 의 종목 대표 색 검사도 함께 맞춘다.
