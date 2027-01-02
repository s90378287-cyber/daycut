import SwiftUI

/// 월간 캘린더. 기록이 있는 날은 그날의 썸네일(사진 또는 영상 첫 화면)로 채운다.
struct MonthCalendarGrid: View {
    @Environment(CutStore.self) private var store

    let month: CutMonth
    let onSelect: (CutDay) -> Void

    private static let weekdaySymbols = ["S", "M", "T", "W", "T", "F", "S"]
    private let columns = Array(repeating: GridItem(.flexible(), spacing: DCSpacing.xs), count: 7)

    var body: some View {
        let today = CutDay.today()
        let calendar = Calendar.daycut
        let leadingBlanks = (month.firstDay.weekday(calendar: calendar) - calendar.firstWeekday + 7) % 7

        VStack(spacing: DCSpacing.s) {
            HStack(spacing: DCSpacing.xs) {
                ForEach(0..<7, id: \.self) { index in
                    Text(Self.weekdaySymbols[index])
                        .font(DCFont.weekdayHeader)
                        .foregroundStyle(index == 0 ? DCColor.textSecondary : DCColor.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: DCSpacing.xs) {
                ForEach(0..<leadingBlanks, id: \.self) { index in
                    Color.clear
                        .aspectRatio(DCLayout.calendarCellAspect, contentMode: .fit)
                        .id("blank-\(index)")
                }
                ForEach(month.days) { day in
                    let cut = store.cut(on: day)
                    let isFuture = day > today
                    Button {
                        onSelect(day)
                    } label: {
                        CalendarDayCell(
                            day: day,
                            thumbnailURL: cut.flatMap { store.fileURL($0.media.thumbnailPath) },
                            isVideo: cut?.media.kind == .video,
                            isToday: day == today,
                            isFuture: isFuture
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(isFuture)
                    .accessibilityLabel(accessibilityLabel(day: day, cut: cut, isToday: day == today))
                    .accessibilityIdentifier("calendar.day.\(day.key)")
                }
            }
        }
        .accessibilityIdentifier("home.calendar")
    }

    /// "12월 3일, 오늘, 기록 있음, 테니스" — 종목은 컷에 골라 둔 것만 (1.5: 컷 상세에서 바꾸면 같이 바뀐다)
    private func accessibilityLabel(day: CutDay, cut: WorkoutCut?, isToday: Bool) -> String {
        var parts = [L10n.monthDay(day)]
        if isToday { parts.append(L10n.s("오늘")) }
        parts.append(cut != nil ? L10n.s("기록 있음") : L10n.s("기록 없음"))
        if let category = cut?.category { parts.append(category.title) }
        return parts.joined(separator: ", ")
    }
}

/// 캘린더 한 칸 (1.4)
/// - 빈 칸: 테두리 없이 은은한 면(`cellSurface`) + 또렷한 날짜 숫자
/// - 오늘: 포인트 색 얇은 테두리 + 포인트 색 숫자
/// - 기록한 칸: 썸네일 위 왼쪽 위에 검정 → 투명 그라데이션(스크림)을 깔아 밝은 사진에서도 숫자가 읽힌다.
///   영상 칸은 오른쪽 아래 재생 표시 뒤에도 얕은 스크림.
/// - 아직 오지 않은 날: 면 없이 흐린 숫자만
struct CalendarDayCell: View {
    let day: CutDay
    let thumbnailURL: URL?
    let isVideo: Bool
    let isToday: Bool
    let isFuture: Bool

    private var hasCut: Bool { thumbnailURL != nil }

    var body: some View {
        RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
            .fill(isFuture ? Color.clear : DCColor.cellSurface)
            .aspectRatio(DCLayout.calendarCellAspect, contentMode: .fit)
            .overlay {
                if let thumbnailURL {
                    CutThumbnail(url: thumbnailURL)
                }
            }
            .overlay {
                if hasCut {
                    // 위쪽 약 40% 에만 얕게: 사진 대부분은 그대로 보인다
                    LinearGradient(
                        stops: [
                            .init(color: DCColor.scrim, location: 0),
                            .init(color: .clear, location: 0.4),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .allowsHitTesting(false)
                }
            }
            .overlay(alignment: .topLeading) {
                Text("\(day.day)")
                    .font(DCFont.dayNumber)
                    .foregroundStyle(numberColor)
                    .padding(.horizontal, DCSpacing.xs + 1)
                    .padding(.vertical, DCSpacing.xs)
            }
            .overlay(alignment: .bottomTrailing) {
                if isVideo {
                    Image(systemName: "play.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(Color.white)
                        .padding(DCSpacing.xs)
                        .background(
                            RadialGradient(
                                colors: [DCColor.scrim, .clear],
                                center: .bottomTrailing,
                                startRadius: 0,
                                endRadius: 22
                            )
                        )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous))
            .overlay {
                if isToday {
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .strokeBorder(DCColor.accentInk, lineWidth: DCLayout.todayStroke)
                }
            }
            .contentShape(Rectangle())
    }

    private var numberColor: Color {
        if hasCut { return Color.white }
        if isToday { return DCColor.accentInk }
        if isFuture { return DCColor.textTertiary }
        return DCColor.textSecondary
    }
}

/// 파일에서 읽은 썸네일을 칸에 꽉 채워 보여 준다.
struct CutThumbnail: View {
    let url: URL
    @State private var image: UIImage?

    var body: some View {
        GeometryReader { proxy in
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            } else {
                DCColor.surfaceRaised
            }
        }
        .task(id: url) {
            image = ThumbnailLoader.shared.cached(url)
            if image == nil {
                image = await ThumbnailLoader.shared.load(url)
            }
        }
    }
}
