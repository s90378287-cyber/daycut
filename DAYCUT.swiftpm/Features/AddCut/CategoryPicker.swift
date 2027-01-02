import SwiftUI

/// 운동 종목 태그 (선택). 다시 누르면 선택이 풀린다.
/// 기록 추가 화면과 컷 상세의 종목 바꾸기 시트(`CutCategoryButton`, 1.5)가 함께 쓴다.
struct CategoryPicker: View {
    @Binding var selection: WorkoutCategory?
    /// "안 골라도 저장돼요" 안내 (기록 추가 화면에서만)
    var showsOptionalHint = true

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack(spacing: DCSpacing.s) {
                Text(L10n.s("종목"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                if showsOptionalHint {
                    Text(L10n.s("안 골라도 저장돼요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                }
            }
            ScrollView(.horizontal) {
                HStack(spacing: DCSpacing.s) {
                    ForEach(WorkoutCategory.allCases) { category in
                        Button {
                            selection = selection == category ? nil : category
                        } label: {
                            DCChip(
                                title: category.title,
                                symbolName: category.symbolName,
                                isSelected: selection == category
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selection == category ? .isSelected : [])
                        .accessibilityIdentifier("addCut.category.\(category.rawValue)")
                    }
                }
                .padding(.vertical, DCSpacing.xxs)
            }
            .scrollIndicators(.hidden)
        }
    }
}
