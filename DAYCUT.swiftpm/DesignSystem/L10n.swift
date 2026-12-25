import Foundation

/// 앱 화면 언어 (테마 · 언어 시트). 기본 = 시스템 따라가기.
/// UserDefaults(`app.language`)에 저장한다. 바뀌면 `ThemedRoot` 가 화면 전체를 새 언어로 다시 그린다.
enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case korean = "ko"
    case english = "en"

    static let storageKey = "app.language"

    var id: String { rawValue }

    static var stored: AppLanguage {
        AppLanguage(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") ?? .system
    }

    /// 선택지 이름: 언어 이름은 그 언어로 쓴다 (한국어 · English). 시스템 따라가기만 지금 화면 언어로.
    var title: String {
        switch self {
        case .system: return L10n.s("시스템 따라가기")
        case .korean: return "한국어"
        case .english: return "English"
        }
    }
}

/// 화면 문자열 · 날짜 표기 (한국어 기본 + 영어).
///
/// - 문자열은 `Resources/Localizable.xcstrings` (원문 언어 = 한국어, 키 = 한국어 원문). 번역이 없으면 키(한국어)를 그대로 보여 준다.
/// - 앱 안 언어 설정(시스템 · 한국어 · English)을 따르려고, 고른 언어의 `.lproj` 번들에서 찾는다.
///   (`String(localized:)` · `Text("…")` 는 늘 시스템 언어로 찾아서 앱 안 설정을 따를 수 없다)
/// - 숫자가 들어가는 문자열은 `f(_:_:)` 로, 키에 `%lld` · `%@` · `%.1f` 서식을 그대로 쓴다.
/// - 스탬프 · 카드 · 영상에 그려지는 글자(한글 탭 문구, `12월 17일` 날짜 스티커, `DAYCUT` 워터마크 · 브랜드)는 여기서 바꾸지 않는다.
///   저장된 컷이 언어와 상관없이 같은 그림으로 나와야 한다.
enum L10n {
    static let supportedLanguages = ["ko", "en"]

    /// 자체 점검이 언어를 잠깐 고정할 때 쓴다 (nil = 앱 설정 · 시스템을 따른다)
    static var overrideLanguage: String? {
        get { lock.withLock { _overrideLanguage } }
        set { lock.withLock { _overrideLanguage = newValue } }
    }

    private static let lock = NSLock()
    private static var _overrideLanguage: String?
    private static var cachedBundle: (language: String, bundle: Bundle)?
    private static var formatters: [String: DateFormatter] = [:]

    /// 문자열 카탈로그가 들어 있는 번들 (Swift Playgrounds · SwiftPM 빌드 = 패키지 리소스 번들, Xcode 프로젝트 빌드 = 앱 번들)
    static var resourceBundle: Bundle {
        #if SWIFT_PACKAGE
        return Bundle.module
        #else
        return Bundle.main
        #endif
    }

    /// 시스템 언어 중 앱이 지원하는 첫 언어. 둘 다 아니면 한국어(기본).
    /// 시스템 언어가 바뀌면 iOS 가 앱을 다시 켜므로 한 번만 계산한다.
    static let systemLanguage: String = {
        for preferred in Locale.preferredLanguages {
            let code = Locale(identifier: preferred).language.languageCode?.identifier ?? preferred
            if supportedLanguages.contains(code) { return code }
        }
        return "ko"
    }()

    /// 지금 화면 언어 코드 ("ko" · "en")
    static var language: String {
        if let overrideLanguage { return overrideLanguage }
        switch AppLanguage.stored {
        case .korean: return "ko"
        case .english: return "en"
        case .system: return systemLanguage
        }
    }

    static var isEnglish: Bool { language == "en" }

    /// 고른 언어의 `.lproj` 번들 (없으면 리소스 번들 그대로 → 키 = 한국어가 보인다)
    static var bundle: Bundle {
        let language = self.language
        return lock.withLock {
            if let cachedBundle, cachedBundle.language == language { return cachedBundle.bundle }
            let base = resourceBundle
            let bundle = base.path(forResource: language, ofType: "lproj").flatMap(Bundle.init(path:)) ?? base
            cachedBundle = (language, bundle)
            return bundle
        }
    }

    /// 날짜 · 숫자 표기 로캘. 시스템 언어와 같으면 시스템 지역 설정을 그대로 쓴다.
    static var locale: Locale {
        let language = self.language
        if Locale.current.language.languageCode?.identifier == language { return Locale.current }
        return Locale(identifier: language == "en" ? "en_US" : "ko_KR")
    }

    /// 화면 문자열 (키 = 한국어 원문)
    static func s(_ key: String) -> String {
        bundle.localizedString(forKey: key, value: key, table: "Localizable")
    }

    /// 숫자 · 글자가 들어가는 화면 문자열. 키는 서식 문자열 (예: `"%lld컷을 9:16 영상으로 잇는 중…"`)
    static func f(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: s(key), locale: locale, arguments: arguments)
    }

    // MARK: - 날짜

    /// "12월 17일" · "December 17"
    static func monthDay(_ day: CutDay) -> String {
        formatter(template: "MMMMd").string(from: day.date())
    }

    /// "12월" · "December"
    static func monthName(_ month: Int) -> String {
        let symbols = formatter(template: "MMMM").standaloneMonthSymbols ?? []
        guard (1...12).contains(month), symbols.count == 12 else { return "\(month)" }
        return symbols[month - 1]
    }

    /// "2026년 12월" · "December 2026"
    static func monthYear(_ month: CutMonth) -> String {
        formatter(template: "yMMMM").string(from: CutDay(year: month.year, month: month.month, day: 1).date())
    }

    private static func formatter(template: String) -> DateFormatter {
        let locale = self.locale
        let key = "\(locale.identifier)|\(template)"
        return lock.withLock {
            if let cached = formatters[key] { return cached }
            let formatter = DateFormatter()
            // CutDay 는 그레고리력 날짜다 (Calendar.daycut 은 로캘이 ko_KR 로 고정이라 표기에는 쓰지 않는다)
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            calendar.timeZone = Calendar.daycut.timeZone
            formatter.locale = locale
            formatter.calendar = calendar
            formatter.timeZone = calendar.timeZone
            formatter.setLocalizedDateFormatFromTemplate(template)
            formatters[key] = formatter
            return formatter
        }
    }
}
