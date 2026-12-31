import SwiftUI
import UserNotifications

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
        // 자동 리캡 알림을 누르면 그 기간 리캡을 연다 (앱이 꺼져 있다가 알림으로 켜질 때도 받도록 시작할 때 연결한다)
        UNUserNotificationCenter.current().delegate = RecapNotificationDelegate.shared
        #if DEBUG
        DebugSelfTest.runIfRequested()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ThemedRoot {
                HomeView()
                    // 위젯 요약(App Group): 컷이 바뀔 때 · 앱 활성화 · 날짜 변경 · 테마/언어 변경 때 다시 쓴다
                    .modifier(WidgetSyncModifier())
            }
            .environment(store)
        }
    }
}

/// 테마(다크 · 라이트 · 포인트 색)와 화면 언어를 앱 전체에 적용한다. 바뀌면 바로 다시 그린다.
/// 언어가 바뀌면 화면을 처음부터 다시 만든다(`id`) — 이미 만든 문자열까지 새 언어로 바뀌게.
struct ThemedRoot<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue

    var body: some View {
        content()
            .id(languageRaw)
            .environment(\.locale, L10n.locale)
            .preferredColorScheme(DCColor.colorScheme)
            .tint(DCColor.accentInk)
    }
}
