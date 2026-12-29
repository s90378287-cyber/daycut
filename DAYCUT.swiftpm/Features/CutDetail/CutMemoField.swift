import SwiftUI

/// 한 줄 메모 입력칸 (최대 `WorkoutCut.memoLimit` 자, 줄바꿈은 빈칸으로). 컷 상세 메모 카드와 스탬프 편집기가 함께 쓴다.
struct CutMemoField: View {
    @Binding var text: String
    /// 접근성 ID (컷 상세 `detail.memoField`, 스탬프 편집기 `stamp.memoField`)
    let identifier: String
    var isFocused: FocusState<Bool>.Binding
    /// 여러 줄로 감아 보여 줄지 (컷 상세). 스탬프 편집기는 한 줄 + [완료] 로 키보드를 닫는다.
    var wraps = true

    var body: some View {
        field
            .font(DCFont.body)
            .foregroundStyle(DCColor.textPrimary)
            .focused(isFocused)
            .padding(.horizontal, DCSpacing.m)
            .padding(.vertical, DCSpacing.s)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                    .fill(DCColor.background)
            )
            .accessibilityLabel(L10n.s("한 줄 메모"))
            .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private var field: some View {
        if wraps {
            TextField(L10n.s("오늘 운동 한 줄 (선택)"), text: limited, axis: .vertical)
                .lineLimit(1...3)
        } else {
            TextField(L10n.s("오늘 운동 한 줄 (선택)"), text: limited)
                .submitLabel(.done)
                .onSubmit { isFocused.wrappedValue = false }
        }
    }

    /// 최대 글자 수까지만 받는다 (줄바꿈은 빈칸으로 — 한 줄 메모)
    private var limited: Binding<String> {
        Binding {
            text
        } set: { newValue in
            text = WorkoutCut.limitedMemoInput(newValue)
        }
    }
}

/// "12/80" 글자 수
struct CutMemoCounter: View {
    let text: String

    var body: some View {
        Text(verbatim: "\(text.count)/\(WorkoutCut.memoLimit)")
            .font(DCFont.caption.monospacedDigit())
            .foregroundStyle(DCColor.textTertiary)
            .accessibilityHidden(true)
    }
}
