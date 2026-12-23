# 종목 스티커 그림 도구

종목 스티커(`sp.*`) 72종의 원본. 앱 빌드에는 쓰이지 않는다 (Python 3 만 있으면 된다).
종목마다 **대표 = 그 종목 동작을 하는 파인라인 인물**, 그 뒤 = 장비 · 소품 선화.

| 파일 | 하는 일 |
|---|---|
| `figure.py` | 인물 엔진. 관절 각도(또는 IK)로 몸을 세우고, 굵기가 줄어드는 몸 부분의 **윤곽선만** 한 굵기로 그린다. 앞 부분이 덮은 뒤 선은 지우고, 정한 자리에서 선을 살짝 끊는다 |
| `figures.py` | 종목별 포즈 22개 (얼굴 · 머리카락 없음, 작은 머리, 긴 팔다리, 관절에서 분명히 꺾이는 곧은 뼈 + 둥근 코너) |
| `design.py` | 장비 · 소품 그림(140 단위로 그림) + `DESIGNS` 목록. `normalized` 가 모두 100×100 · 같은 여백 · 같은 선 두께로 맞춘다 |
| `generate_swift.py` | `DESIGNS` → `DAYCUT.swiftpm/Services/Story/SportStickerArt.swift` (자동 생성 파일) |
| `preview.py` | 콘택트 시트 SVG (위: 어두운 바탕 + 화이트 선 / 아래: 밝은 바탕 + 블랙 선) |

```sh
python3 -I tools/sport-stickers/generate_swift.py DAYCUT.swiftpm/Services/Story/SportStickerArt.swift
python3 -I tools/sport-stickers/preview.py /tmp/sport-sheet.svg 8   # 한 줄에 8개, 브라우저로 열거나 캡처
```

규칙
- 한 가지 색 파인라인만 그린다. 색은 앱이 고른다. 글자 · 배경판 금지, 면(`fill`)은 축구공 무늬처럼 꼭 필요한 작은 것만.
- 선 두께는 하나(`figure.S` = 1.6, 100 단위), 끝 · 이음은 둥글게 (앱이 `.round` 로 그린다).
- 모든 그림은 100×100 안 가운데, 여백 6 으로 맞춘다.
- 인물: 얼굴 · 머리카락 · 옷 면 없음 (성별 중립 단순 원 머리), 동작 방향이 한눈에 읽히게. 소품은 몸 실루엣 밖으로 분리.
- `DESIGNS` 의 이름은 `Models/SportDoodle.swift` 의 case 이름과 같아야 한다. 새 아이템은 두 곳에 함께 추가한다.
- 프리셋 id(`sp.<SportDoodle rawValue>`)는 저장된 컷이 쓰므로 바꾸지 않는다. 대표 그림을 바꿀 때 예전 그림은 새 id 로 남긴다.
- 외부 이미지를 베끼거나 따라 그리지 않는다 (좌표로 직접 만든 오리지널 벡터).
