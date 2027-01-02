import SwiftUI

/// 월간 결산 · 자동 리캡 만들기 전 미리보기 (1.4): 그 기간 컷(최대 4장)을 9:16 칸에 콜라주로 채우고,
/// 아래에 "N컷 · 약 M초" 를 얹는다. 영상을 만들면 이 자리에서 바로 재생된다 (`RecapView.preview`).
///
/// 배치: 1장 = 꽉 채움, 2장 = 위아래 반씩, 3장 = 위 한 장 + 아래 두 장, 4장 = 2×2.
struct RecapCollagePreview: View {
    let thumbnailURLs: [URL]
    let cutCount: Int
    let seconds: Double

    /// "12컷 · 약 18초"
    private var summary: String {
        L10n.f("%lld컷", cutCount) + " · " + L10n.f("약 %lld초", Int(seconds.rounded(.up)))
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            collage
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.55),
                    .init(color: DCColor.scrim, location: 1),
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: DCSpacing.xxs) {
                Text(summary)
                    .font(DCFont.bodyStrong.monospacedDigit())
                    .foregroundStyle(Color.white)
                Text(L10n.s("영상 만들기를 누르면 여기서 재생돼요"))
                    .font(DCFont.caption)
                    .foregroundStyle(Color.white.opacity(0.7))
            }
            .padding(DCSpacing.m)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(summary)
        .accessibilityIdentifier("recap.collage")
    }

    @ViewBuilder
    private var collage: some View {
        let urls = Array(thumbnailURLs.prefix(4))
        let gap: CGFloat = 2
        switch urls.count {
        case 0:
            Color.clear
        case 1:
            CutThumbnail(url: urls[0])
        case 2:
            VStack(spacing: gap) {
                CutThumbnail(url: urls[0])
                CutThumbnail(url: urls[1])
            }
        case 3:
            VStack(spacing: gap) {
                CutThumbnail(url: urls[0])
                HStack(spacing: gap) {
                    CutThumbnail(url: urls[1])
                    CutThumbnail(url: urls[2])
                }
            }
        default:
            VStack(spacing: gap) {
                HStack(spacing: gap) {
                    CutThumbnail(url: urls[0])
                    CutThumbnail(url: urls[1])
                }
                HStack(spacing: gap) {
                    CutThumbnail(url: urls[2])
                    CutThumbnail(url: urls[3])
                }
            }
        }
    }
}
