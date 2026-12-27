import SwiftUI

/// 컷 상세의 한 줄 메모 카드 (선택, 최대 80자).
///
/// - 메모가 있으면 글을 보여 주고, 누르면 고친다. 없으면 "한 줄 메모 남기기" 칸만 보인다.
/// - 고치는 중에는 1~3줄 입력칸 + [저장] · [취소]. 저장은 `CutStore.updateMemo` (앞뒤 공백 정리 · 빈 글자는 지움).
/// - 메모는 이 화면에만 보이고 9:16 카드 · 월간 영상에는 그리지 않는다.
struct CutMemoCard: View {
    /// 지금 저장된 메모 (없으면 nil)
    let memo: String?
    /// 저장 (실패하면 throw → 입력칸을 그대로 두고 안내)
    let onSave: (String?) throws -> Void

    @State private var isEditing = false
    @State private var draft = ""
    @State private var errorMessage: String?
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack {
                Text(L10n.s("한 줄 메모"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                if isEditing {
                    Text(verbatim: "\(draft.count)/\(WorkoutCut.memoLimit)")
                        .font(DCFont.caption.monospacedDigit())
                        .foregroundStyle(DCColor.textTertiary)
                        .accessibilityHidden(true)
                }
            }
            if isEditing {
                editor
            } else {
                display
            }
            if let errorMessage {
                Text(errorMessage)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(DCSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(isEditing ? DCColor.accentInk : DCColor.line, lineWidth: 1)
        )
    }

    /// 저장된 메모 (없으면 남기기 안내). 누르면 고치기.
    private var display: some View {
        Button {
            draft = memo ?? ""
            errorMessage = nil
            isEditing = true
            isFocused = true
        } label: {
            HStack(alignment: .top, spacing: DCSpacing.s) {
                if let memo {
                    Text(memo)
                        .font(DCFont.body)
                        .foregroundStyle(DCColor.textPrimary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(L10n.s("오늘 운동 한 줄 (선택)"))
                        .font(DCFont.body)
                        .foregroundStyle(DCColor.textTertiary)
                }
                Spacer(minLength: 0)
                Image(systemName: "pencil")
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textSecondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(memo.map { L10n.f("한 줄 메모: %@", $0) } ?? L10n.s("한 줄 메모 남기기"))
        .accessibilityHint(L10n.s("눌러서 고쳐요"))
        .accessibilityIdentifier("detail.memo")
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            TextField(L10n.s("오늘 운동 한 줄 (선택)"), text: limitedDraft, axis: .vertical)
                .lineLimit(1...3)
                .font(DCFont.body)
                .foregroundStyle(DCColor.textPrimary)
                .focused($isFocused)
                .padding(.horizontal, DCSpacing.m)
                .padding(.vertical, DCSpacing.s)
                .background(
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .fill(DCColor.background)
                )
                .accessibilityLabel(L10n.s("한 줄 메모"))
                .accessibilityIdentifier("detail.memoField")
            HStack(spacing: DCSpacing.s) {
                Button(L10n.s("취소")) {
                    isFocused = false
                    isEditing = false
                    errorMessage = nil
                }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("detail.memoCancel")
                Spacer()
                Button(L10n.s("저장")) { save() }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("detail.memoSave")
            }
            .font(DCFont.bodyStrong)
        }
    }

    /// 최대 글자 수까지만 받는다 (줄바꿈은 빈칸으로 — 한 줄 메모)
    private var limitedDraft: Binding<String> {
        Binding {
            draft
        } set: { newValue in
            draft = String(newValue.replacingOccurrences(of: "\n", with: " ").prefix(WorkoutCut.memoLimit))
        }
    }

    private func save() {
        do {
            try onSave(draft)
            isFocused = false
            isEditing = false
            errorMessage = nil
        } catch {
            errorMessage = L10n.s("메모를 저장하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }
}
