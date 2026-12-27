import SwiftUI
import UIKit
import WidgetKit

/// 오늘의 컷 위젯: 홈 화면 작은 크기 · 잠금 화면 원형 · 잠금 화면 사각.
struct TodayCutWidget: Widget {
    static let kind = "DaycutTodayCut"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: TodayCutProvider()) { entry in
            TodayCutWidgetView(entry: entry)
        }
        .configurationDisplayName(Text(verbatim: L10n.s("오늘의 컷")))
        .description(Text(verbatim: L10n.s("오늘 남긴 컷과 연속 기록을 보여 줘요.")))
        .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryRectangular])
        // 작은 위젯은 썸네일을 가장자리까지 채우고 여백은 화면 코드에서 준다
        .contentMarginsDisabled()
    }
}

struct TodayCutEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let thumbnail: UIImage?
}

/// 지금 + 다음 자정 두 칸을 만든다. 자정에는 앱을 열지 않아도 "오늘 아직" · 연속 기록을 날짜에 맞춰 바꾼다.
struct TodayCutProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayCutEntry {
        // 갤러리 · 불러오는 중 자리: 기록 없음 상태 (가짜 기록을 보여 주지 않는다)
        let stored = WidgetSnapshotStore.shared.read()
        var empty = WidgetSnapshot.empty()
        empty.language = stored?.language
        if let stored { empty.setTheme(stored.theme) }
        L10n.overrideLanguage = empty.language
        return TodayCutEntry(date: Date(), snapshot: empty, thumbnail: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodayCutEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayCutEntry>) -> Void) {
        let now = Date()
        let calendar = Calendar.daycut
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) ?? now.addingTimeInterval(86_400)
        let nextMidnight = calendar.startOfDay(for: tomorrow)
        completion(Timeline(entries: [entry(at: now), entry(at: nextMidnight)], policy: .atEnd))
    }

    private func entry(at date: Date) -> TodayCutEntry {
        let store = WidgetSnapshotStore.shared
        let day = CutDay(date: date)
        let snapshot = (store.read() ?? .empty(today: day, now: date)).adjusted(to: day)
        // 앱에서 고른 화면 언어로 그린다 (없으면 시스템 언어)
        L10n.overrideLanguage = snapshot.language
        let thumbnail = store.thumbnailURL(for: snapshot).flatMap { UIImage(contentsOfFile: $0.path) }
        return TodayCutEntry(date: date, snapshot: snapshot, thumbnail: thumbnail)
    }
}
