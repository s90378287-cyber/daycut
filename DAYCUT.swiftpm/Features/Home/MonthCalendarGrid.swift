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
                    .accessibilityLabel(accessibilityLabel(day: day, hasCut: cut != nil, isToday: day == today))
                    .accessibilityIdentifier("calendar.day.\(day.key)")
                }
            }
        }
        .accessibilityIdentifier("home.calendar")
    }

    private func accessibilityLabel(day: CutDay, hasCut: Bool, isToday: Bool) -> String {
        var parts = ["\(day.month)월 \(day.day)일"]
        if isToday { parts.append("오늘") }
        parts.append(hasCut ? "기록 있음" : "기록 없음")
        return parts.joined(separator: ", ")
    }
}

/// 캘린더 한 칸
struct CalendarDayCell: View {
    let day: CutDay
    let thumbnailURL: URL?
    let isVideo: Bool
    let isToday: Bool
    let isFuture: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
            .fill(isFuture ? Color.clear : DCColor.surface)
            .aspectRatio(DCLayout.calendarCellAspect, contentMode: .fit)
            .overlay {
                if let thumbnailURL {
                    CutThumbnail(url: thumbnailURL)
                }
            }
            .overlay(alignment: .topLeading) {
                Text("\(day.day)")
                    .font(DCFont.dayNumber)
                    .foregroundStyle(numberColor)
                    .shadow(color: thumbnailURL == nil ? .clear : .black.opacity(0.6), radius: 2)
                    .padding(DCSpacing.xs)
            }
            .overlay(alignment: .bottomTrailing) {
                if isVideo {
                    Image(systemName: "play.fill")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(DCColor.stampWhite)
                        .shadow(color: .black.opacity(0.6), radius: 2)
                        .padding(DCSpacing.xs)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isToday ? 2 : 1)
            }
            .contentShape(Rectangle())
    }

    private var numberColor: Color {
        if isFuture { return DCColor.textTertiary }
        // 썸네일 위 숫자는 바탕 모드와 상관없이 흰 글자 + 그림자
        if thumbnailURL != nil { return DCColor.stampWhite }
        if isToday { return DCColor.accentForeground }
        return DCColor.textPrimary
    }

    private var borderColor: Color {
        if isToday { return DCColor.accentForeground }
        return isFuture ? DCColor.line.opacity(0.5) : Color.clear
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
