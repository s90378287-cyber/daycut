import SwiftUI

/// "14 CUTS" 같은 작은 배지
struct DCBadge: View {
    let text: String
    var filled = true

    var body: some View {
        Text(text)
            .font(DCFont.badge)
            .tracking(0.6)
            .foregroundStyle(filled ? DCColor.onAccent : DCColor.textSecondary)
            .padding(.horizontal, DCSpacing.s)
            .padding(.vertical, DCSpacing.xs)
            .background(
                Capsule().fill(filled ? DCColor.accent : Color.clear)
            )
            .overlay(
                Capsule().strokeBorder(filled ? Color.clear : DCColor.line, lineWidth: 1)
            )
    }
}

/// 아직 만들지 않은 기능 표시
struct DCComingSoonBadge: View {
    var body: some View {
        DCBadge(text: L10n.s("준비 중"), filled: false)
    }
}

/// 화면 아래 큰 버튼 (라임)
struct DCPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DCFont.button)
            .foregroundStyle(isEnabled ? DCColor.onAccent : DCColor.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: DCLayout.primaryButtonHeight)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.button, style: .continuous)
                    .fill(isEnabled ? DCColor.accent : DCColor.surfaceRaised)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// 테두리만 있는 보조 버튼
struct DCSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DCFont.bodyStrong)
            .foregroundStyle(isEnabled ? DCColor.textPrimary : DCColor.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.button, style: .continuous)
                    .fill(DCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DCRadius.button, style: .continuous)
                    .strokeBorder(DCColor.line, lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// 운동 종목 선택 칩
struct DCChip: View {
    let title: String
    var symbolName: String?
    let isSelected: Bool

    var body: some View {
        HStack(spacing: DCSpacing.xs) {
            if let symbolName {
                Image(systemName: symbolName)
                    .font(DCFont.caption)
            }
            Text(title)
                .font(DCFont.caption)
        }
        .foregroundStyle(isSelected ? DCColor.onAccent : DCColor.textPrimary)
        .padding(.horizontal, DCSpacing.m)
        .padding(.vertical, DCSpacing.s)
        .background(Capsule().fill(isSelected ? DCColor.accent : DCColor.surface))
        .overlay(Capsule().strokeBorder(isSelected ? Color.clear : DCColor.line, lineWidth: 1))
    }
}
