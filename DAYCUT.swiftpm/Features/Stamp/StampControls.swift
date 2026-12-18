import SwiftUI

/// 스탬프 고르기: 탭(스티커 · 종목 · 날짜 · 한글 · ENGLISH) → 스탬프 → 색(화이트/블랙) → 위치(네 모서리)
struct StampControls: View {
    @Binding var stamp: StampSelection?
    @Binding var group: StampPreset.Group
    let context: StampContext

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.l) {
            section("스탬프") {
                HStack(spacing: DCSpacing.s) {
                    ForEach(StampPreset.Group.allCases) { item in
                        Button {
                            group = item
                        } label: {
                            DCChip(title: item.title, isSelected: group == item)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(group == item ? .isSelected : [])
                        .accessibilityIdentifier("stamp.group.\(item.rawValue)")
                    }
                }

                if group == .sticker || group == .sport {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: DCSpacing.s)], spacing: DCSpacing.s) {
                        noneChip
                        ForEach(presets) { preset in
                            presetButton(preset, thumbnailHeight: 56)
                        }
                    }
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: DCSpacing.s) {
                            noneChip
                            ForEach(presets) { preset in
                                presetButton(preset, thumbnailHeight: 40)
                            }
                        }
                        .padding(.vertical, DCSpacing.xxs)
                    }
                    .scrollIndicators(.hidden)
                }
            }

            section("색") {
                HStack(spacing: DCSpacing.s) {
                    ForEach(StampSelection.Tone.allCases) { tone in
                        let isSelected = stamp?.tone == tone
                        Button {
                            stamp?.tone = tone
                        } label: {
                            DCChip(title: tone == .white ? "화이트" : "블랙", isSelected: isSelected)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("stamp.tone.\(tone.rawValue)")
                    }
                }
            }
            .disabled(stamp == nil)
            .opacity(stamp == nil ? 0.4 : 1)

            section("위치") {
                HStack(spacing: DCSpacing.s) {
                    ForEach(StampSelection.Position.allCases) { position in
                        let isSelected = stamp?.position == position
                        Button {
                            stamp?.position = position
                        } label: {
                            Image(systemName: symbol(for: position))
                                .font(DCFont.bodyStrong)
                                .foregroundStyle(isSelected ? DCColor.onAccent : DCColor.textPrimary)
                                .frame(width: 52, height: 40)
                                .background(
                                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                                        .fill(isSelected ? DCColor.accent : DCColor.surface)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(label(for: position))
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                        .accessibilityIdentifier("stamp.position.\(position.rawValue)")
                    }
                }
            }
            .disabled(stamp == nil)
            .opacity(stamp == nil ? 0.4 : 1)
        }
    }

    private var presets: [StampPreset] {
        StampPreset.listed(in: group, selectedID: stamp?.presetID, category: context.category)
    }

    /// 칩 그림은 칩 바탕에서 잘 보이는 색으로 그린다 (다크 → 화이트, 라이트 → 블랙).
    /// 실제로 고른 색은 위 캔버스 미리보기에 그대로 보인다.
    private var thumbnailTone: StampSelection.Tone {
        DCColor.colorScheme == .dark ? .white : .black
    }

    private var noneChip: some View {
        Button {
            stamp = nil
        } label: {
            DCChip(title: "없음", isSelected: stamp == nil)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(stamp == nil ? .isSelected : [])
        .accessibilityIdentifier("stamp.none")
    }

    /// 글자 스탬프는 글자 칩, 스티커는 작은 그림 타일
    private func presetButton(_ preset: StampPreset, thumbnailHeight: CGFloat) -> some View {
        let isSelected = stamp?.presetID == preset.id
        let title = preset.text(for: context)
        return Button {
            select(preset)
        } label: {
            if preset.isSticker {
                StickerTile(
                    image: StickerThumbnails.image(for: preset, context: context, tone: thumbnailTone, height: thumbnailHeight),
                    height: thumbnailHeight,
                    caption: preset.group == .sport ? title : nil,
                    isSelected: isSelected
                )
            } else {
                DCChip(
                    title: title,
                    symbolName: preset.showsSportIcon ? context.category?.symbolName : nil,
                    isSelected: isSelected
                )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("stamp.preset.\(preset.id)")
    }

    private func select(_ preset: StampPreset) {
        stamp = StampSelection(
            presetID: preset.id,
            tone: stamp?.tone ?? StampSelection.default.tone,
            position: stamp?.position ?? StampSelection.default.position
        )
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            Text(title)
                .font(DCFont.bodyStrong)
                .foregroundStyle(DCColor.textPrimary)
            content()
        }
    }

    private func symbol(for position: StampSelection.Position) -> String {
        switch position {
        case .topLeading: return "arrow.up.left"
        case .topTrailing: return "arrow.up.right"
        case .bottomLeading: return "arrow.down.left"
        case .bottomTrailing: return "arrow.down.right"
        }
    }

    private func label(for position: StampSelection.Position) -> String {
        switch position {
        case .topLeading: return "왼쪽 위"
        case .topTrailing: return "오른쪽 위"
        case .bottomLeading: return "왼쪽 아래"
        case .bottomTrailing: return "오른쪽 아래"
        }
    }
}

/// 스티커 고르기 타일 (선택되면 포인트 색 테두리).
/// 종목 스티커는 그림에 글자가 없어서 타일 아래에 작은 이름표(caption)를 단다.
private struct StickerTile: View {
    let image: UIImage?
    let height: CGFloat
    var caption: String? = nil
    let isSelected: Bool

    var body: some View {
        VStack(spacing: DCSpacing.xxs) {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                } else {
                    Color.clear
                }
            }
            .frame(height: height)
            if let caption {
                Text(caption)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(minWidth: height)
        .padding(DCSpacing.s)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(isSelected ? DCColor.accent : DCColor.line, lineWidth: isSelected ? 3 : 1)
        )
    }
}

/// 스티커 칩 그림 캐시 (같은 그림을 화면이 바뀔 때마다 다시 그리지 않는다)
@MainActor
enum StickerThumbnails {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone, height: CGFloat) -> UIImage? {
        let key = "\(preset.id)|\(tone.rawValue)|\(preset.text(for: context))|\(Int(height))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = StampRenderer.thumbnail(for: preset, context: context, tone: tone, height: height) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }
}
