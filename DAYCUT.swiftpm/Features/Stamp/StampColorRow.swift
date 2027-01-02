import SwiftUI
import UIKit

/// 선택한 스탬프의 색 고르기: 화이트 · 블랙 · 포인트 색 6개 + 직접 고르기(색상 선택기).
/// 1.4: 이름 칩 대신 동그라미 한 줄 (고르면 바깥에 포인트 색 고리). 이름은 접근성 라벨로 읽어 준다.
/// 색은 글자 · 종목 선 · 날짜 스티커 바탕 · 다이컷 테두리에 쓰인다 (그래픽 스티커 그림은 제 색 그대로).
struct StampColorRow: View {
    /// 지금 고른 스탬프의 색 (고른 스탬프가 없으면 nil)
    let ink: StampInk?
    let onSelect: (StampInk) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: DCSpacing.m) {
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

                // 직접 고르기: 시스템 색상 선택기 동그라미 (고른 뒤에는 옆에 #RRGGBB)
                HStack(spacing: DCSpacing.xs) {
                    ColorPicker(L10n.s("색 직접 고르기"), selection: customColor, supportsOpacity: false)
                        .labelsHidden()
                        .padding(DCSpacing.xxs)
                        .overlay(Circle().strokeBorder(isCustom ? DCColor.accentInk : Color.clear, lineWidth: 2))
                        .accessibilityAddTraits(isCustom ? .isSelected : [])
                        .accessibilityIdentifier("stamp.color.custom")
                    if isCustom, let hex = ink?.hex {
                        Text(hex)
                            .font(DCFont.caption.monospacedDigit())
                            .foregroundStyle(DCColor.textSecondary)
                            .accessibilityIdentifier("stamp.color.customHex")
                    }
                }
            }
            .padding(.vertical, DCSpacing.xxs)
            .padding(.horizontal, DCSpacing.xxs)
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

    /// 색 동그라미 (선택되면 바깥 포인트 색 고리). 이름은 버튼의 접근성 라벨.
    private func swatch(title: String, color: Color, isSelected: Bool) -> some View {
        Circle()
            .fill(color)
            .frame(width: DCLayout.swatchSize, height: DCLayout.swatchSize)
            .overlay(Circle().strokeBorder(DCColor.line, lineWidth: 1))
            .padding(3)
            .overlay(Circle().strokeBorder(isSelected ? DCColor.accentInk : Color.clear, lineWidth: 2))
            .contentShape(Circle())
    }
}
