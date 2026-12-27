import SwiftUI
import UIKit
import WidgetKit

/// 위젯 크기별 화면. 색 · 글꼴은 앱 토큰(`DCPalette` · `DCFont` · `DCSpacing`)만 쓰고, 테마는 앱이 넘긴 값을 따른다.
struct TodayCutWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayCutEntry

    private var snapshot: WidgetSnapshot { entry.snapshot }
    /// 오늘 남겼으면 오늘 컷 상세, 아직이면 오늘의 컷 남기기
    private var link: DaycutLink { snapshot.todayRecorded ? .today : .add }

    var body: some View {
        content
            .widgetURL(link.url)
            .environment(\.locale, L10n.locale)
    }

    @ViewBuilder
    private var content: some View {
        switch family {
        case .accessoryCircular:
            StreakCircleView(snapshot: snapshot)
        case .accessoryRectangular:
            StreakRectangleView(snapshot: snapshot)
        default:
            TodayCutSmallView(snapshot: snapshot, thumbnail: entry.thumbnail)
        }
    }
}

// MARK: - 홈 화면 (작은 크기)

private struct TodayCutSmallView: View {
    let snapshot: WidgetSnapshot
    let thumbnail: UIImage?

    private var colors: DCPalette { DCPalette(theme: snapshot.theme) }

    var body: some View {
        Group {
            if snapshot.todayRecorded {
                recorded
            } else {
                callToAction
            }
        }
        .padding(DCSpacing.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { background }
    }

    @ViewBuilder
    private var background: some View {
        if snapshot.todayRecorded, let thumbnail {
            ZStack {
                Image(uiImage: thumbnail)
                    .resizable()
                    .scaledToFill()
                // 글자가 읽히도록 아래쪽을 어둡게 (스탬프 검정 토큰)
                LinearGradient(
                    colors: [DCColor.stampBlack.opacity(0), DCColor.stampBlack.opacity(0.7)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
        } else {
            colors.background
        }
    }

    private var hasPhoto: Bool { thumbnail != nil }
    private var ink: Color { hasPhoto ? DCColor.stampWhite : colors.textPrimary }
    private var subInk: Color { hasPhoto ? DCColor.stampWhite.opacity(0.85) : colors.textSecondary }

    /// 오늘 남겼을 때: 썸네일 + 종목 + 연속
    private var recorded: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            Text(verbatim: "DAYCUT.")
                .font(DCFont.wordmark)
                .foregroundStyle(ink)
            Spacer(minLength: 0)
            HStack(spacing: DCSpacing.xs) {
                Image(systemName: snapshot.todayCategory?.symbolName ?? "checkmark.circle.fill")
                Text(verbatim: snapshot.todayCategory?.title ?? L10n.s("오늘 완료"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .font(DCFont.bodyStrong)
            .foregroundStyle(ink)
            if let memo = snapshot.todayMemo {
                Text(verbatim: memo)
                    .font(DCFont.caption)
                    .foregroundStyle(subInk)
                    .lineLimit(1)
            }
            if snapshot.streakCurrent > 0 {
                StreakCapsule(count: snapshot.streakCurrent, colors: colors)
            }
        }
    }

    /// 아직일 때: 오늘의 컷 남기기
    private var callToAction: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            Text(verbatim: "DAYCUT.")
                .font(DCFont.wordmark)
                .foregroundStyle(colors.textPrimary)
            if snapshot.streakCurrent > 0 {
                Text(verbatim: L10n.f("%lld일 연속", snapshot.streakCurrent))
                    .font(DCFont.caption.monospacedDigit())
                    .foregroundStyle(colors.accentInk)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
            Image(systemName: "plus")
                .font(DCFont.button)
                .foregroundStyle(colors.onAccent)
                .frame(width: 40, height: 40)
                .background(Circle().fill(colors.accent))
                .widgetAccentable()
            Text(verbatim: L10n.s("오늘의 컷 남기기"))
                .font(DCFont.bodyStrong)
                .foregroundStyle(colors.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
    }
}

/// "12일 연속" 포인트 배지
private struct StreakCapsule: View {
    let count: Int
    let colors: DCPalette

    var body: some View {
        Text(verbatim: L10n.f("%lld일 연속", count))
            .font(DCFont.badge)
            .foregroundStyle(colors.onAccent)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, DCSpacing.s)
            .padding(.vertical, DCSpacing.xxs)
            .background(Capsule().fill(colors.accent))
            .widgetAccentable()
    }
}

// MARK: - 잠금 화면

/// 원형: 연속 일수 (0이면 빈 링). 오늘 남겼으면 링이 꽉 차고, 아직이면 점선.
private struct StreakCircleView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            Circle()
                .stroke(style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: snapshot.todayRecorded ? [] : [3, 4]))
                .opacity(snapshot.streakCurrent == 0 ? 0.45 : 1)
                .padding(DCSpacing.xs)
                .widgetAccentable()
            if snapshot.streakCurrent > 0 {
                VStack(spacing: 0) {
                    Text(verbatim: "\(snapshot.streakCurrent)")
                        .font(DCFont.screenTitle.monospacedDigit())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(verbatim: L10n.s("연속"))
                        .font(DCFont.weekdayHeader)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .padding(.horizontal, DCSpacing.s)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: snapshot.streakCurrent > 0 ? L10n.f("%lld일 연속", snapshot.streakCurrent) : L10n.s("연속 기록 없음")))
        .containerBackground(for: .widget) { Color.clear }
    }
}

/// 사각: "DAYCUT · 12일 연속" + 오늘 완료 / 아직
private struct StreakRectangleView: View {
    let snapshot: WidgetSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.xxs) {
            Text(verbatim: L10n.f("DAYCUT · %lld일 연속", snapshot.streakCurrent))
                .font(DCFont.bodyStrong.monospacedDigit())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .widgetAccentable()
            HStack(spacing: DCSpacing.xs) {
                Image(systemName: snapshot.todayRecorded ? "checkmark.circle.fill" : "circle")
                Text(verbatim: snapshot.todayRecorded ? L10n.s("오늘 완료") : L10n.s("오늘 아직 안 남겼어요"))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .font(DCFont.caption)
            if snapshot.todayRecorded, let category = snapshot.todayCategory {
                Text(verbatim: category.title)
                    .font(DCFont.caption)
                    .lineLimit(1)
                    .opacity(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(for: .widget) { Color.clear }
    }
}
