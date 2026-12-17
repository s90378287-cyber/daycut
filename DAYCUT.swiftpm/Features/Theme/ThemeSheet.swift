import SwiftUI
import UIKit

/// 앱 테마 바꾸기: 바탕(다크/라이트) + 포인트 색(기본 5종 · 직접 고르기).
/// 고르는 즉시 저장되고, 뒤에 보이는 홈 화면(오늘 테두리 · N CUTS 배지 · 주요 버튼 · 선택된 칩)에도 바로 반영된다.
struct ThemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    private let store = ThemeStore.shared

    var body: some View {
        let theme = store.theme
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.xl) {
                    ThemePreviewCard()

                    section("바탕") {
                        HStack(spacing: DCSpacing.s) {
                            ForEach(ThemeMode.allCases) { mode in
                                ModeTile(mode: mode, isSelected: theme.mode == mode) {
                                    store.setMode(mode)
                                }
                            }
                        }
                    }

                    section("포인트 색") {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: DCSpacing.s), count: 3), spacing: DCSpacing.s) {
                            ForEach(AccentPreset.allCases) { preset in
                                AccentSwatch(
                                    title: preset.title,
                                    color: Color(dc: preset.rgb),
                                    isSelected: theme.accent == .preset(preset)
                                ) {
                                    store.setAccent(preset)
                                }
                                .accessibilityIdentifier("theme.accent.\(preset.rawValue)")
                            }
                            CustomAccentSwatch(store: store, isSelected: isCustom(theme.accent))
                        }
                        Text("버튼 위 글자색은 포인트 색 밝기에 맞춰 검정/흰색으로 자동으로 바뀌어요.")
                            .font(DCFont.caption)
                            .foregroundStyle(DCColor.textTertiary)
                    }

                    Button("기본 테마로 되돌리기") {
                        store.reset()
                    }
                    .buttonStyle(DCSecondaryButtonStyle())
                    .disabled(theme == .default)
                    .accessibilityIdentifier("theme.reset")
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle("앱 테마")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                        .font(DCFont.bodyStrong)
                        .accessibilityIdentifier("theme.done")
                }
            }
        }
        .dcThemed()
    }

    private func isCustom(_ accent: AccentChoice) -> Bool {
        if case .custom = accent { return true }
        return false
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            Text(title)
                .font(DCFont.bodyStrong)
                .foregroundStyle(DCColor.textPrimary)
            content()
        }
    }
}

/// 지금 테마로 그린 작은 홈 미리보기 (배지 · 오늘 칸 · 선택된 칩 · 주요 버튼)
private struct ThemePreviewCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            HStack {
                Text("DAYCUT.")
                    .font(DCFont.wordmark)
                    .tracking(1.2)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                DCBadge(text: "N CUTS")
            }
            HStack(spacing: DCSpacing.xs) {
                ForEach(0..<5, id: \.self) { index in
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .fill(DCColor.surfaceRaised)
                        .aspectRatio(DCLayout.calendarCellAspect, contentMode: .fit)
                        .overlay {
                            if index == 2 {
                                RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                                    .strokeBorder(DCColor.accentForeground, lineWidth: 2)
                            }
                        }
                        .overlay(alignment: .topLeading) {
                            Text("\(index + 15)")
                                .font(DCFont.dayNumber)
                                .foregroundStyle(index == 2 ? DCColor.accentForeground : DCColor.textPrimary)
                                .padding(DCSpacing.xs)
                        }
                }
            }
            HStack(spacing: DCSpacing.s) {
                DCChip(title: "러닝", symbolName: "figure.run", isSelected: true)
                DCChip(title: "요가", symbolName: "figure.yoga", isSelected: false)
            }
            Label("오늘의 컷 남기기", systemImage: "plus")
                .font(DCFont.button)
                .foregroundStyle(DCColor.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: DCLayout.primaryButtonHeight)
                .background(
                    RoundedRectangle(cornerRadius: DCRadius.button, style: .continuous)
                        .fill(DCColor.accent)
                )
        }
        .padding(DCSpacing.l)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(DCColor.line, lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("테마 미리보기")
        .accessibilityIdentifier("theme.preview")
    }
}

/// 다크 / 라이트 고르기 칸
private struct ModeTile: View {
    let mode: ThemeMode
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let sample = AppTheme(mode: mode, accent: ThemeStore.shared.theme.accent)
        Button(action: action) {
            VStack(alignment: .leading, spacing: DCSpacing.s) {
                RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                    .fill(Color(dc: sample.background))
                    .frame(height: 56)
                    .overlay(alignment: .bottomLeading) {
                        HStack(spacing: DCSpacing.xs) {
                            Capsule().fill(Color(dc: sample.textPrimary)).frame(width: 28, height: 6)
                            Capsule().fill(Color(dc: sample.accentFill)).frame(width: 18, height: 6)
                        }
                        .padding(DCSpacing.s)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                            .strokeBorder(DCColor.line, lineWidth: 1)
                    )
                HStack {
                    Text(mode.title)
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isSelected ? DCColor.accentForeground : DCColor.textTertiary)
                }
            }
            .padding(DCSpacing.s)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .fill(DCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .strokeBorder(isSelected ? DCColor.accentForeground : DCColor.line, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(mode.title) 바탕")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("theme.mode.\(mode.rawValue)")
    }
}

/// 포인트 색 동그라미 + 이름
private struct AccentSwatch: View {
    let title: String
    let color: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SwatchLabel(title: title, isSelected: isSelected) {
                Circle().fill(color)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 직접 고르기: iOS 기본 색 고르기(ColorPicker). 고른 색은 바로 포인트 색이 된다.
private struct CustomAccentSwatch: View {
    let store: ThemeStore
    let isSelected: Bool

    var body: some View {
        SwatchLabel(title: "직접 고르기", isSelected: isSelected) {
            ColorPicker("직접 고르기", selection: Binding(
                get: { Color(dc: store.lastCustomAccent) },
                set: { store.setCustomAccent(DCRGB(color: $0)) }
            ), supportsOpacity: false)
            .labelsHidden()
            .scaleEffect(1.25)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("theme.accent.custom")
    }
}

private struct SwatchLabel<Swatch: View>: View {
    let title: String
    let isSelected: Bool
    @ViewBuilder let swatch: () -> Swatch

    var body: some View {
        VStack(spacing: DCSpacing.xs) {
            swatch()
                .frame(width: 36, height: 36)
                .padding(DCSpacing.xs)
                .overlay(
                    Circle().strokeBorder(isSelected ? DCColor.textPrimary : Color.clear, lineWidth: 2)
                )
            Text(title)
                .font(DCFont.caption)
                .foregroundStyle(isSelected ? DCColor.textPrimary : DCColor.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, DCSpacing.s)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
    }
}

extension DCRGB {
    /// SwiftUI 색 → sRGB 숫자 (넓은 색 영역 값은 0...1 로 자른다)
    init(color: Color) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: &a)
        self.init(Double(r), Double(g), Double(b))
    }
}
