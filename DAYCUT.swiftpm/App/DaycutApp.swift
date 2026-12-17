import SwiftUI

/// DAYCUT 앱 진입점.
/// 회원가입 · 서버 없이 기기 안(`Documents/cuts`)에 바로 저장한다.
@main
struct DaycutApp: App {
    @State private var store = CutStore.makeDefault()

    init() {
        // 지난번에 저장하지 않고 끝난 임시 원본 영상을 치운다
        MediaTempFiles.removeAll()
        // 공유하려고 만든 9:16 카드 · 월간 영상 임시 파일도 치운다
        StoryComposer.removeTemporaryFiles()
        #if DEBUG
        DebugSelfTest.runIfRequested()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(DCColor.accent)
        }
    }
}
