import SwiftUI

/// 앱 테마 고르기 (홈 오른쪽 위 팔레트 버튼).
///
/// 배경(다크 · 라이트)과 포인트 색(프리셋 5종 · 직접 고르기)을 고르면 뒤의 홈 화면까지 바로 바뀐다.
/// 포인트 색이 밝으면 버튼 글자는 검정, 어두우면 흰색으로 자동으로 맞춘다.
/// 언어(시스템 따라가기 · 한국어 · English)는 시트를 닫을 때 적용한다 — 언어가 바뀌면 화면 전체를 다시 그리기 때문.
struct ThemeSheet: View {
    @Environment(\.dismiss) private var dismiss
    private let store = ThemeStore.shared
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue
    /// 이 시트에서 고른 언어 (닫을 때 `languageRaw` 에 저장)
    @State private var pendingLanguage = AppLanguage.stored

    var body: some View {
        let theme = store.theme

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DCSpacing.xl) {
                    ThemePreviewCard()

                    section(L10n.s("배경")) {
                        HStack(spacing: DCSpacing.s) {
                            ForEach(AppTheme.Mode.allCases) { mode in
                                Button {
                                    store.setMode(mode)
                                } label: {
                                    DCChip(
                                        title: mode.title,
                                        symbolName: mode == .dark ? "moon.fill" : "sun.max.fill",
                                        isSelected: theme.mode == mode
                                    )
                                }
                                .buttonStyle(.plain)
                                .accessibilityAddTraits(theme.mode == mode ? .isSelected : [])
                                .accessibilityIdentifier("theme.mode.\(mode.rawValue)")
                            }
                        }
                    }

                    section(L10n.s("포인트 색")) {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 96), spacing: DCSpacing.s)],
                            alignment: .leading,
                            spacing: DCSpacing.s
                        ) {
                            ForEach(AppTheme.Accent.presets) { accent in
                                AccentSwatch(
                                    title: accent.title,
                                    rgb: accent.presetRGB ?? theme.customRGB,
                                    isSelected: theme.accent == accent
                                ) {
                                    store.setAccent(accent)
                                }
                                .accessibilityIdentifier("theme.accent.\(accent.rawValue)")
                            }
                        }

                        ColorPicker(selection: customColor, supportsOpacity: false) {
                            HStack(spacing: DCSpacing.s) {
                                Circle()
                                    .fill(Color(theme.customRGB))
                                    .frame(width: 22, height: 22)
                                    .overlay(Circle().strokeBorder(DCColor.line, lineWidth: 1))
                                Text(L10n.s("직접 고르기"))
                                    .font(DCFont.bodyStrong)
                                    .foregroundStyle(DCColor.textPrimary)
                                if theme.accent == .custom {
                                    Text(L10n.s("사용 중"))
                                        .font(DCFont.caption)
                                        .foregroundStyle(DCColor.textSecondary)
                                }
                            }
                        }
                        .padding(.horizontal, DCSpacing.m)
                        .padding(.vertical, DCSpacing.s)
                        .background(
                            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                                .fill(DCColor.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                                .strokeBorder(theme.accent == .custom ? DCColor.accentInk : DCColor.line, lineWidth: theme.accent == .custom ? 2 : 1)
                        )
                        .accessibilityAddTraits(theme.accent == .custom ? .isSelected : [])
                        .accessibilityIdentifier("theme.custom")
                    }

                    languageSection

                    Button(L10n.s("기본 테마로 되돌리기")) {
                        store.reset()
                    }
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textSecondary)
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier("theme.reset")
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .scrollIndicators(.hidden)
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle(L10n.s("테마 · 언어"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.s("완료")) { dismiss() }
                        .accessibilityIdentifier("theme.done")
                }
            }
        }
        .preferredColorScheme(DCColor.colorScheme)
        .tint(DCColor.accentInk)
        .onDisappear {
            if pendingLanguage.rawValue != languageRaw { languageRaw = pendingLanguage.rawValue }
        }
    }

    /// 언어 / Language: 잘못 골라도 찾을 수 있게 제목은 두 언어로 쓴다
    private var languageSection: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            Text(verbatim: "언어 / Language")
                .font(DCFont.bodyStrong)
                .foregroundStyle(DCColor.textPrimary)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DCSpacing.s) { languageChips }
                VStack(alignment: .leading, spacing: DCSpacing.s) { languageChips }
            }
            Text(pendingLanguage.rawValue == languageRaw ? L10n.s("날짜 · 월 표기도 이 언어를 따라요") : L10n.s("닫으면 고른 언어로 바뀌어요"))
                .font(DCFont.caption)
                .foregroundStyle(DCColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("theme.language.hint")
        }
    }

    @ViewBuilder private var languageChips: some View {
        ForEach(AppLanguage.allCases) { language in
            Button {
                pendingLanguage = language
            } label: {
                DCChip(
                    title: language.title,
                    symbolName: language == .system ? "globe" : nil,
                    isSelected: pendingLanguage == language
                )
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(pendingLanguage == language ? .isSelected : [])
            .accessibilityIdentifier("theme.language.\(language.rawValue)")
        }
    }

    private var customColor: Binding<Color> {
        Binding(
            get: { Color(store.theme.customRGB) },
            set: { store.setCustomColor(ThemeRGB(UIColor($0))) }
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
}

/// 포인트 색 하나 (동그란 색 + 이름)
private struct AccentSwatch: View {
    let title: String
    let rgb: ThemeRGB
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: DCSpacing.xs) {
                Circle()
                    .fill(Color(rgb))
                    .frame(width: 40, height: 40)
                    .overlay {
                        if isSelected {
                            Image(systemName: "checkmark")
                                .font(DCFont.bodyStrong)
                                .foregroundStyle(DCColor.onAccent)
                        }
                    }
                    .overlay(Circle().strokeBorder(DCColor.line, lineWidth: 1))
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
                    .fill(isSelected ? DCColor.surfaceRaised : DCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .strokeBorder(isSelected ? DCColor.accentInk : DCColor.line, lineWidth: isSelected ? 2 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 테마 미리보기: 오늘 칸 테두리 · N CUTS 배지 · 선택된 칩 · 메인 버튼
private struct ThemePreviewCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            HStack {
                Text(L10n.s("미리보기"))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                Spacer()
                DCBadge(text: "12 CUTS")
            }
            HStack(spacing: DCSpacing.s) {
                ForEach(15...18, id: \.self) { day in
                    let isToday = day == 17
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .fill(DCColor.surfaceRaised)
                        .aspectRatio(DCLayout.calendarCellAspect, contentMode: .fit)
                        .overlay(alignment: .topLeading) {
                            Text("\(day)")
                                .font(DCFont.dayNumber)
                                .foregroundStyle(isToday ? DCColor.accentInk : DCColor.textPrimary)
                                .padding(DCSpacing.xs)
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                                .strokeBorder(isToday ? DCColor.accentInk : Color.clear, lineWidth: 2)
                        }
                }
            }
            .frame(maxHeight: 72)
            HStack(spacing: DCSpacing.s) {
                DCChip(title: L10n.s("러닝"), symbolName: "figure.run", isSelected: true)
                DCChip(title: L10n.s("테니스"), symbolName: "tennisball", isSelected: false)
            }
            Label(L10n.s("오늘의 컷 남기기"), systemImage: "plus")
                .font(DCFont.button)
                .foregroundStyle(DCColor.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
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
        .accessibilityLabel(L10n.s("테마 미리보기"))
        .accessibilityIdentifier("theme.preview")
    }
}
