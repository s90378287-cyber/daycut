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
            ThemedRoot {
                HomeView()
            }
            .environment(store)
        }
    }
}

/// 지금 테마의 시스템 색 구성(다크/라이트)과 포인트 색을 앱 전체에 건다.
/// 테마를 바꾸면 Observation 으로 이 View 가 다시 그려지며 바로 반영된다.
/// 시트 · 전체 화면 표시도 각자 이 모양을 쓴다 (`dcThemed()`).
struct ThemedRoot<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        content().dcThemed()
    }
}

extension View {
    /// 테마의 다크/라이트 · 포인트 색을 건다 (앱 루트 · 시트 · 전체 화면 표시).
    /// 부르는 쪽의 body 에서 테마를 읽어 값으로 넘기므로, 테마가 바뀌면 부른 View 가 다시 그려지며 함께 바뀐다.
    func dcThemed() -> some View {
        modifier(DCThemedModifier(theme: ThemeStore.shared.theme))
    }
}

private struct DCThemedModifier: ViewModifier {
    let theme: AppTheme

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(theme.mode == .dark ? .dark : .light)
            .tint(Color(dc: theme.accentForeground))
    }
}
