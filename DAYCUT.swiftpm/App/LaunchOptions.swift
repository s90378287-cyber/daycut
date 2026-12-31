import Foundation

/// 화면 캡처용 실행 옵션 (DEBUG 빌드에서만 동작).
///
/// GitHub Actions 가 시뮬레이터에서 화면을 캡처할 때 실행 인자로 넘긴다.
///   예) 앱 실행 인자: -openAddCut YES, -openRecap YES, -openTheme YES, -openSettings YES, -openWeeklyRecap YES
///   영어 화면 캡처는 -AppleLanguages "(en)" -AppleLocale en_US 를 함께 넘긴다.
/// 실행 인자는 UserDefaults 의 인자 영역으로 들어오므로 UserDefaults 로 읽는다.
/// 릴리스(App Store) 빌드에서는 항상 기본값을 쓴다. 가짜 기록은 넣지 않는다.
enum LaunchOptions {
    /// 앱을 켜자마자 기록 추가 화면을 연다
    static var opensAddCut: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openAddCut")
        #else
        return false
        #endif
    }

    /// 앱을 켜자마자 이번 달 월간 결산 화면을 연다 (기록이 없으면 빈 상태)
    static var opensRecap: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openRecap")
        #else
        return false
        #endif
    }

    /// 앱을 켜자마자 설정 시트(오늘의 컷 알림)를 연다
    static var opensSettings: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openSettings")
        #else
        return false
        #endif
    }

    /// 월간 결산 영상을 가벼운 경로(360×640 · 15fps · 클립마다 0.5초 · 무음)로 만든다.
    /// UI 테스트(DaycutUITests)만 `-fastRecapExport YES` 로 넘긴다: 느린 시뮬레이터에서 긴 렌더링을 기다리지 않기 위해.
    /// 화면 캡처 · 자체 점검(`-runSelfTest`) · 일반 실행은 넘기지 않으니 원래 품질(`StoryExporter.RecapQuality.full`)이다.
    static var fastRecapExport: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "fastRecapExport")
        #else
        return false
        #endif
    }

    /// 앱을 켜자마자 이번 주(월~일) 자동 리캡 화면을 연다 (영상은 만들지 않고, "본 기간"으로 남기지 않는다)
    static var opensWeeklyRecap: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openWeeklyRecap")
        #else
        return false
        #endif
    }

    /// 앱을 켜자마자 테마 · 언어 시트를 연다
    static var opensTheme: Bool {
        #if DEBUG
        return UserDefaults.standard.bool(forKey: "openTheme")
        #else
        return false
        #endif
    }
}
