import SwiftUI

/// "이번 달 영상 미리보기" 배너. 월말을 기다리지 않고 지금까지 모인 컷으로 결산 영상을 본다.
/// 컷이 하나도 없는 달에는 비활성. (FeatureFlags.monthlyRecap 이 꺼져 있으면 "준비 중")
struct RecapPreviewBanner: View {
    let month: CutMonth
    let cutCount: Int
    let onOpen: () -> Void

    var body: some View {
        let isReady = FeatureFlags.monthlyRecap
        let isCurrent = month == CutMonth.current()

        Button {
            onOpen()
        } label: {
            HStack(spacing: DCSpacing.m) {
                Image(systemName: "film.stack")
                    .font(.system(size: 18, weight: .regular))
                    .foregroundStyle(isReady && cutCount > 0 ? DCColor.accentInk : DCColor.textTertiary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                    HStack(spacing: DCSpacing.s) {
                        Text(isCurrent ? L10n.s("이번 달 영상 미리보기") : L10n.f("%@ 영상 미리보기", L10n.monthName(month.month)))
                            .font(DCFont.bodyStrong)
                            .foregroundStyle(isReady ? DCColor.textPrimary : DCColor.textSecondary)
                        if !isReady {
                            DCComingSoonBadge()
                        }
                    }
                    Text(cutCount == 0
                         ? L10n.s("컷이 모이면 9:16 영상으로 이어 붙여요.")
                         : L10n.f("지금까지 모인 %lld컷을 9:16 영상으로 이어 붙여요.", cutCount))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
            .padding(.horizontal, DCSpacing.m)
            .padding(.vertical, DCSpacing.s + 2)
            .background(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous).fill(DCColor.cellSurface))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!isReady || cutCount == 0)
        .accessibilityIdentifier("home.recapPreview")
    }
}
