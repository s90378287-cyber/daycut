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
    /// 버튼 높이 (주 버튼 옆에 나란히 둘 때는 `DCLayout.primaryButtonHeight`)
    var height: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    init(height: CGFloat = 48) {
        self.height = height
    }

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(DCFont.bodyStrong)
            .foregroundStyle(isEnabled ? DCColor.textPrimary : DCColor.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: height)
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
        // 1.4: 고르지 않은 칩은 테두리 없이 면만 (둥근 테두리 칩이 겹겹이 쌓여 보이지 않게)
        .background(Capsule().fill(isSelected ? DCColor.accent : DCColor.surface))
    }
}

/// 미니멀 언더라인 탭 (1.4): 글자 + 고르면 아래 포인트 색 밑줄. 둥근 테두리 없이 가볍게.
struct DCUnderlineTab: View {
    let title: String
    let isSelected: Bool
    var compact = false

    var body: some View {
        VStack(spacing: DCSpacing.xs) {
            Text(title)
                .font(compact ? DCFont.caption : (isSelected ? DCFont.tabSelected : DCFont.tab))
                .foregroundStyle(isSelected ? DCColor.textPrimary : DCColor.textTertiary)
                .lineLimit(1)
                .fixedSize()
            Capsule()
                .fill(isSelected ? DCColor.accentInk : Color.clear)
                .frame(height: DCLayout.tabUnderline)
        }
        .padding(.horizontal, compact ? DCSpacing.xs : DCSpacing.s)
        .padding(.top, DCSpacing.xs)
        .contentShape(Rectangle())
    }
}
