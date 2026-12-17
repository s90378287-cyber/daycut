import SwiftUI

/// 스탬프 고르기: 묶음(한글 · ENGLISH · 날짜·종목) → 스탬프 → 색(화이트/블랙) → 위치(네 모서리)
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

                ScrollView(.horizontal) {
                    HStack(spacing: DCSpacing.s) {
                        Button {
                            stamp = nil
                        } label: {
                            DCChip(title: "없음", isSelected: stamp == nil)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(stamp == nil ? .isSelected : [])
                        .accessibilityIdentifier("stamp.none")

                        ForEach(presets) { preset in
                            let isSelected = stamp?.presetID == preset.id
                            Button {
                                select(preset)
                            } label: {
                                DCChip(
                                    title: preset.text(for: context),
                                    symbolName: preset.showsSportIcon ? context.category?.symbolName : nil,
                                    isSelected: isSelected
                                )
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                            .accessibilityIdentifier("stamp.preset.\(preset.id)")
                        }
                    }
                    .padding(.vertical, DCSpacing.xxs)
                }
                .scrollIndicators(.hidden)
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
        StampPreset.all.filter { $0.group == group }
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
