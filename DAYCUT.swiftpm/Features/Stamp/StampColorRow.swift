import SwiftUI
import UIKit

/// 선택한 스탬프의 색 고르기: 화이트 · 블랙 · 포인트 색 6개 칩 + 직접 고르기(색상 선택기).
/// 색은 글자 · 종목 선 · 날짜 스티커 바탕 · 다이컷 테두리에 쓰인다 (그래픽 스티커 그림은 제 색 그대로).
struct StampColorRow: View {
    /// 지금 고른 스탬프의 색 (고른 스탬프가 없으면 nil)
    let ink: StampInk?
    let onSelect: (StampInk) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: DCSpacing.s) {
                ForEach(StampColorPreset.allCases) { preset in
                    let isSelected = ink == preset.ink
                    Button {
                        onSelect(preset.ink)
                    } label: {
                        swatch(title: preset.title, color: Color(uiColor: preset.ink.uiColor), isSelected: isSelected)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(preset.title)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier(preset.accessibilityID)
                }

                // 직접 고르기: 시스템 색상 선택기 동그라미 + "직접"(고른 뒤에는 #RRGGBB)
                HStack(spacing: DCSpacing.xs) {
                    ColorPicker(L10n.s("색 직접 고르기"), selection: customColor, supportsOpacity: false)
                        .labelsHidden()
                        .accessibilityAddTraits(isCustom ? .isSelected : [])
                        .accessibilityIdentifier("stamp.color.custom")
                    Text(isCustom ? (ink?.hex ?? L10n.s("직접")) : L10n.s("직접"))
                        .font(DCFont.caption)
                        .foregroundStyle(isCustom ? DCColor.onAccent : DCColor.textPrimary)
                        .accessibilityIdentifier("stamp.color.customHex")
                }
                .padding(.leading, DCSpacing.xs)
                .padding(.trailing, DCSpacing.m)
                .padding(.vertical, DCSpacing.xxs)
                .background(Capsule().fill(isCustom ? DCColor.accent : DCColor.surface))
                .overlay(Capsule().strokeBorder(isCustom ? Color.clear : DCColor.line, lineWidth: 1))
            }
            .padding(.vertical, DCSpacing.xxs)
        }
        .scrollIndicators(.hidden)
    }

    /// 칩 8개와 다른 색을 고른 상태인지
    private var isCustom: Bool {
        guard let ink else { return false }
        return StampColorPreset.matching(ink) == nil
    }

    private var customColor: Binding<Color> {
        Binding {
            Color(uiColor: ink?.uiColor ?? .white)
        } set: { color in
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
            guard resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return }
            onSelect(StampInk(unitRed: Double(red), green: Double(green), blue: Double(blue)))
        }
    }

    /// 색 동그라미 + 이름 (선택되면 포인트 색 칩)
    private func swatch(title: String, color: Color, isSelected: Bool) -> some View {
        HStack(spacing: DCSpacing.xs) {
            Circle()
                .fill(color)
                .frame(width: 16, height: 16)
            .overlay(Circle().strokeBorder(DCColor.line, lineWidth: 1))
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
