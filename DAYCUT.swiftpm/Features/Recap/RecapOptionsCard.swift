import SwiftUI

/// 월간 결산 옵션: 인트로 카드 · 붙인 스탬프 · 전환 · 오디오(원본 현장 소리 / 무음).
/// 날짜는 따로 고르지 않는다 — 컷마다 편집 화면에서 붙인 스탬프(날짜 스탬프 포함)가 그대로 합성된다.
struct RecapOptionsCard: View {
    /// 인트로 카드 설명 (월간 "월 · 컷 수 · DAYCUT." / 자동 리캡 "기간 · 컷 수 · DAYCUT.")
    var introDetail: String
    @Binding var includeIntro: Bool
    @Binding var showStamps: Bool
    @Binding var transitionRaw: String
    @Binding var audioRaw: String

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.l) {
            Toggle(isOn: $includeIntro) {
                optionTitle(L10n.s("인트로 타이틀 카드"), detail: introDetail)
            }
            .accessibilityIdentifier("recap.includeIntro")

            Toggle(isOn: $showStamps) {
                optionTitle(L10n.s("붙였던 스티커 그대로 표시"), detail: L10n.s("날짜마다 붙인 스탬프 · 스티커를 위치 · 크기 · 회전 · 색 그대로"))
            }
            .accessibilityIdentifier("recap.showStamps")

            VStack(alignment: .leading, spacing: DCSpacing.s) {
                optionTitle(L10n.s("전환"), detail: nil)
                choiceRow(
                    StoryComposer.Transition.allCases.map { ($0.rawValue, $0.title) },
                    selection: $transitionRaw,
                    idPrefix: "recap.transition"
                )
            }

            VStack(alignment: .leading, spacing: DCSpacing.s) {
                optionTitle(L10n.s("오디오"), detail: L10n.s("배경음악은 릴스 · 쇼츠에 올릴 때 넣어 주세요"))
                choiceRow(
                    RecapAudioMode.allCases.map { ($0.rawValue, $0.title) },
                    selection: $audioRaw,
                    idPrefix: "recap.audio"
                )
            }
        }
        .tint(DCColor.accent)
        .padding(DCSpacing.l)
        .background(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous).fill(DCColor.surface))
    }

    private func optionTitle(_ title: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.xxs) {
            Text(title)
                .font(DCFont.bodyStrong)
                .foregroundStyle(DCColor.textPrimary)
            if let detail {
                Text(detail)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
        }
    }

    private func choiceRow(_ choices: [(String, String)], selection: Binding<String>, idPrefix: String) -> some View {
        HStack(spacing: DCSpacing.s) {
            ForEach(choices, id: \.0) { value, title in
                let isSelected = selection.wrappedValue == value
                Button {
                    selection.wrappedValue = value
                } label: {
                    DCChip(title: title, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("\(idPrefix).\(value)")
            }
        }
    }
}
