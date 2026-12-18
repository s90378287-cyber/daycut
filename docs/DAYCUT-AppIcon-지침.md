# DAYCUT 앱 아이콘(AppIcon) 반영 지침

최종 시안 **D3-a 꽉찬형** — 다크 차콜 바탕 위를 꽉 채우는 오프화이트 세로 필름 스트립, 덤벨·운동화 두들과 아래 칸 네온 라임 재생 삼각형.

- 파일: `documents/DAYCUT-AppIcon-1024.png` (1024×1024, RGB, 투명 없음, 모서리 라운딩 없음 — iOS가 알아서 둥글게 깎는다)
- 이 파일을 `DOCUMENTS/DAYCUT-AppIcon-1024.png`로 저장소에 함께 두고 아래를 클로드 코드에 붙여넣는다.

---

## 클로드 코드에 붙여넣을 지시문

DAYCUT 앱 아이콘을 AppIcon 에셋으로 넣고 배포 빌드에서도 인식되게 해 줘.

1. **에셋 카탈로그 만들기**
   - `DAYCUT.swiftpm/Resources/Assets.xcassets/AppIcon.appiconset/` 폴더를 만들고
   - `DOCUMENTS/DAYCUT-AppIcon-1024.png`를 `AppIcon-1024.png`로 복사한 뒤
   - 같은 폴더에 `Contents.json`을 만든다:

```json
{
  "images" : [
    {
      "idiom" : "universal",
      "platform" : "ios",
      "size" : "1024x1024",
      "filename" : "AppIcon-1024.png"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
```

2. **Package.swift**
   - `AppleProductTypes`의 `.iOSApplication(...)`에서 `appIcon: .placeholder(icon: .camera)`를 `appIcon: .asset("AppIcon")`로 바꾼다.
   - `Resources` 폴더는 이미 `.process("Resources")`로 포함돼 있으니 그대로 둔다.

3. **CI 프로젝트 (`ci/project.yml`)**
   - `targets.DAYCUT.sources`에 `../DAYCUT.swiftpm/Resources`를 추가한다(지금 목록에 `Resources`가 빠져 있다).
   - `targets.DAYCUT.settings.base`에 `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`을 추가한다.

4. **검증**
   - 시뮬레이터 빌드 후 생성된 `.app` 안에 `Assets.car`와 `AppIcon` 관련 PNG가 생겼는지, `Info.plist`의 `CFBundleIconName`이 `AppIcon`인지 확인한다.
   - 시뮬레이터 홈 화면(springboard) 스크린샷을 한 장 떠서 아이콘이 실제로 보이는지 확인한다.
   - 기존 셀프 테스트와 UI 테스트는 그대로 통과해야 한다.

5. 작업이 끝나면 커밋·푸시해서 CI가 통과하는지 확인하고, 바뀐 파일 목록과 검증 결과를 요약해 줘.
