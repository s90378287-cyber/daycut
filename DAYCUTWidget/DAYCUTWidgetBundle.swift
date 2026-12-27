import SwiftUI
import WidgetKit

/// DAYCUT 위젯 확장 (CI 의 ci/project.yml 에서만 빌드한다 — Swift Playgrounds 는 위젯 확장을 만들 수 없다).
/// 앱이 App Group 에 써 둔 요약(`WidgetSnapshot`)과 썸네일만 읽는다. 컷 파일 · 네트워크는 쓰지 않는다.
@main
struct DAYCUTWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayCutWidget()
    }
}
