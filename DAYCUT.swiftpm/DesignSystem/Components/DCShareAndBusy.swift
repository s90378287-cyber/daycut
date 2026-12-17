import SwiftUI
import UIKit

/// 시스템 공유 시트 (인스타 스토리 · 릴스 · 메시지 · "이미지/비디오 저장" 등)
struct DCShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// 저장 · 영상 만들기 중 화면을 덮는 표시
struct DCBusyOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
            VStack(spacing: DCSpacing.m) {
                ProgressView()
                    .tint(DCColor.accentForeground)
                Text(message)
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                    .multilineTextAlignment(.center)
            }
            .padding(DCSpacing.xl)
            .background(RoundedRectangle(cornerRadius: DCRadius.card).fill(DCColor.surface))
            .padding(DCSpacing.xl)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("busyOverlay")
    }
}
