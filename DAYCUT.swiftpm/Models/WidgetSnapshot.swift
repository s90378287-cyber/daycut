import Foundation

/// 앱 ↔ 위젯이 함께 쓰는 App Group (`group.com.hanwool.daycut`).
/// 위젯 확장(DAYCUTWidget)도 이 파일을 컴파일한다 → 앱 전용 타입(CutStore 등)을 쓰지 않는다.
enum AppGroup {
    static let identifier = "group.com.hanwool.daycut"

    /// App Group UserDefaults. entitlement 가 없는 빌드(Swift Playgrounds · 서명 없는 시뮬레이터)에서도
    /// 값은 앱 안에만 저장될 뿐 실패하지 않는다.
    static var defaults: UserDefaults? { UserDefaults(suiteName: identifier) }

    /// App Group 컨테이너 폴더 (entitlement 가 없으면 nil → 썸네일은 건너뛴다)
    static var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
    }
}

/// 위젯이 여는 앱 주소 (`daycut://add` · `daycut://today`). 앱 Info.plist 에 URL scheme `daycut` 를 등록한다.
enum DaycutLink: String, CaseIterable {
    /// 오늘의 컷 남기기 화면을 연다
    case add
    /// 오늘 남긴 컷 상세를 연다 (없으면 남기기 화면)
    case today

    static let scheme = "daycut"

    var url: URL { URL(string: "\(Self.scheme)://\(rawValue)")! }

    init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme, let host = url.host?.lowercased() else { return nil }
        self.init(rawValue: host)
    }
}

/// 위젯이 보여 줄 요약. 앱이 저장 · 삭제 · 메모/스탬프 수정 · 앱 활성화 · 날짜 변경 때 다시 쓴다.
/// App Group UserDefaults 에 JSON 으로 둔다 (`WidgetSnapshotStore`). 기기 밖으로 나가지 않는다.
struct WidgetSnapshot: Codable, Equatable {
    var streakCurrent: Int
    var streakLongest: Int
    var todayRecorded: Bool
    var todayCategory: WorkoutCategory?
    var todayMemo: String?
    /// 이번 달 컷 수
    var monthCount: Int
    var updatedAt: Date
    /// App Group 컨테이너 안 썸네일 파일 이름 (`today-thumb.jpg`, 오늘 컷이 없으면 nil)
    var todayThumbnailFile: String?
    /// 이 요약의 "오늘" ("yyyy-MM-dd"). 앱을 열지 않은 채 날짜가 바뀌면 위젯이 `adjusted(to:)` 로 맞춘다.
    var day: String
    /// 앱 화면 언어 ("ko" · "en") · 테마 (위젯도 같은 언어 · 색으로 그린다)
    var language: String?
    var themeMode: String?
    var themeAccent: String?
    var themeCustomHex: String?

    static let thumbnailFileName = "today-thumb.jpg"

    /// 아직 앱이 요약을 쓰지 않았을 때 (기록 없음 상태 — 가짜 기록을 보여 주지 않는다)
    static func empty(today: CutDay = .today(), now: Date = Date()) -> WidgetSnapshot {
        WidgetSnapshot(
            streakCurrent: 0, streakLongest: 0, todayRecorded: false, todayCategory: nil, todayMemo: nil,
            monthCount: 0, updatedAt: now, todayThumbnailFile: nil, day: today.key,
            language: nil, themeMode: nil, themeAccent: nil, themeCustomHex: nil
        )
    }

    var snapshotDay: CutDay? { CutDay(key: day) }

    /// 앱이 고른 테마 (없으면 기본 다크 · 라임)
    var theme: AppTheme {
        var theme = AppTheme.default
        if let raw = themeMode, let mode = AppTheme.Mode(rawValue: raw) { theme.mode = mode }
        if let raw = themeAccent, let accent = AppTheme.Accent(rawValue: raw) { theme.accent = accent }
        if let hex = themeCustomHex, let rgb = ThemeRGB(hex: hex) { theme.customRGB = rgb }
        return theme
    }

    mutating func setTheme(_ theme: AppTheme) {
        themeMode = theme.mode.rawValue
        themeAccent = theme.accent.rawValue
        themeCustomHex = theme.customRGB.hex
    }

    /// 요약을 쓴 날 뒤로 날짜가 바뀌었을 때 위젯이 보여 줄 값.
    /// - 다음 날: 오늘 기록은 아직 없음. 어제 남겼다면 연속은 그대로(어제부터 센다), 아니었다면 0.
    /// - 이틀 이상 지남: 연속 0.  · 달이 바뀌면 이번 달 컷 수 0.
    func adjusted(to today: CutDay, calendar: Calendar = .daycut) -> WidgetSnapshot {
        guard let written = snapshotDay, written < today else { return self }
        var result = self
        result.day = today.key
        result.todayRecorded = false
        result.todayCategory = nil
        result.todayMemo = nil
        result.todayThumbnailFile = nil
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today.date(calendar: calendar))
            .map { CutDay(date: $0, calendar: calendar) }
        if written == yesterday {
            result.streakCurrent = todayRecorded ? streakCurrent : 0
        } else {
            result.streakCurrent = 0
        }
        if written.cutMonth != today.cutMonth {
            result.monthCount = 0
        }
        return result
    }
}

/// App Group 에 요약 · 썸네일을 읽고 쓴다. 자체 점검은 임시 UserDefaults · 폴더로 만든다.
struct WidgetSnapshotStore {
    static let snapshotKey = "widget.snapshot"

    let defaults: UserDefaults?
    /// 썸네일을 두는 폴더 (App Group 컨테이너)
    let directory: URL?

    static var shared: WidgetSnapshotStore {
        WidgetSnapshotStore(defaults: AppGroup.defaults, directory: AppGroup.containerURL)
    }

    static func makeEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        return encoder
    }

    static func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }

    func read() -> WidgetSnapshot? {
        guard let data = defaults?.data(forKey: Self.snapshotKey) else { return nil }
        return try? Self.makeDecoder().decode(WidgetSnapshot.self, from: data)
    }

    func writeSnapshot(_ snapshot: WidgetSnapshot) {
        guard let defaults, let data = try? Self.makeEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: Self.snapshotKey)
    }

    var thumbnailURL: URL? {
        directory?.appendingPathComponent(WidgetSnapshot.thumbnailFileName)
    }

    /// 요약이 가리키는 썸네일 파일 (없으면 nil)
    func thumbnailURL(for snapshot: WidgetSnapshot) -> URL? {
        guard let name = snapshot.todayThumbnailFile, let directory else { return nil }
        let url = directory.appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }
}
