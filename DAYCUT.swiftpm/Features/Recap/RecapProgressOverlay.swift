import SwiftUI

/// 월간 결산 영상을 만드는 · 저장하는 동안 화면 위에 얹는 진행 표시.
/// 진행률(인코딩)이 있으면 막대와 %, 없으면 돌아가는 표시를 보여 준다. 만드는 중에는 취소 버튼이 있다.
/// UI 테스트가 `recap.progress`(라벨 = 안내 문구, 값 = % 또는 "클립 준비 중")와 `recap.cancel` 을 읽는다.
struct RecapProgressOverlay: View {
    let message: String
    let fraction: Double?
    /// nil 이면 취소 버튼을 숨긴다 (사진첩 저장은 멈출 수 없다)
    var onCancel: (() -> Void)?

    private var percentText: String? {
        fraction.map { $0.formatted(.percent.precision(.fractionLength(0))) }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: DCSpacing.m) {
                VStack(spacing: DCSpacing.m) {
                    if let fraction {
                        ProgressView(value: fraction)
                            .tint(DCColor.accentInk)
                    } else {
                        ProgressView()
                            .tint(DCColor.accentInk)
                    }
                    Text(message)
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                        .multilineTextAlignment(.center)
                    if let percentText {
                        Text(percentText)
                            .font(DCFont.caption)
                            .monospacedDigit()
                            .foregroundStyle(DCColor.textSecondary)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(message)
                .accessibilityValue(percentText ?? L10n.s("클립 준비 중"))
                .accessibilityIdentifier("recap.progress")

                if let onCancel {
                    Button(L10n.s("취소"), action: onCancel)
                        .buttonStyle(DCSecondaryButtonStyle())
                        .accessibilityIdentifier("recap.cancel")
                }
            }
            .padding(DCSpacing.xl)
            .background(RoundedRectangle(cornerRadius: DCRadius.card).fill(DCColor.surface))
            .padding(DCSpacing.xl)
        }
    }
}
