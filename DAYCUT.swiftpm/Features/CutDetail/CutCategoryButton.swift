import SwiftUI

/// 컷 상세 정보 줄의 종목 (1.5): [종목 아이콘 + 이름 + ⌄] 버튼 → 기록 추가와 같은 종목 고르기(`CategoryPicker`) 시트.
///
/// 종목을 고르면 바로 저장하고(`onChange`) 시트를 닫는다. 같은 종목을 다시 누르면 선택이 풀려 종목 없음으로 저장된다.
/// 종목이 없는 컷은 "종목 고르기" 로 보인다.
struct CutCategoryButton: View {
    let category: WorkoutCategory?
    /// 새 종목 저장 (실패하면 던진다 → 시트를 닫지 않고 안내)
    let onChange: (WorkoutCategory?) throws -> Void

    @State private var isPicking = false
    @State private var errorMessage: String?

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: DCSpacing.xxs) {
                if let category {
                    Image(systemName: category.symbolName)
                        .foregroundStyle(DCColor.accentInk)
                    Text(category.title)
                        .foregroundStyle(DCColor.textPrimary)
                } else {
                    Text(L10n.s("종목 고르기"))
                        .foregroundStyle(DCColor.textSecondary)
                }
                Image(systemName: "chevron.down")
                    .imageScale(.small)
                    .foregroundStyle(DCColor.textTertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(category.map { L10n.f("종목: %@", $0.title) } ?? L10n.s("종목 고르기"))
        .accessibilityHint(L10n.s("눌러서 종목을 바꿔요"))
        .accessibilityIdentifier("detail.category")
        .sheet(isPresented: $isPicking) {
            picker
        }
    }

    private var picker: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DCSpacing.m) {
                CategoryPicker(selection: Binding(
                    get: { category },
                    set: { save($0) }
                ), showsOptionalHint: false)
                Text(L10n.s("고르면 바로 저장돼요. 같은 종목을 다시 누르면 종목이 빠져요."))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                if let errorMessage {
                    Text(errorMessage)
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, DCSpacing.screen)
            .padding(.top, DCSpacing.s)
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle(L10n.s("종목 바꾸기"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.s("닫기")) { isPicking = false }
                        .accessibilityIdentifier("detail.categoryClose")
                }
            }
        }
        .presentationDetents([.height(DCLayout.categorySheetHeight)])
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .accessibilityIdentifier("detail.categorySheet")
    }

    private func save(_ new: WorkoutCategory?) {
        do {
            try onChange(new)
            errorMessage = nil
            isPicking = false
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
