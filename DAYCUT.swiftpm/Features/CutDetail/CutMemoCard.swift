import SwiftUI

/// 컷 상세의 한 줄 메모 카드 (선택, 최대 80자).
///
/// - 메모가 있으면 글을 보여 주고, 누르면 고친다. 없으면 "한 줄 메모 남기기" 칸만 보인다.
/// - 고치는 중에는 1~3줄 입력칸 + [저장] · [취소]. 저장은 `CutStore.updateMemo` (앞뒤 공백 정리 · 빈 글자는 지움).
/// - 메모는 이 화면에만 보이고 9:16 카드 · 월간 영상에는 그리지 않는다.
/// - 1.4: 평소에는 한 줄 행(아이콘 + 메모 + 연필), 누르면 그 자리에서 입력칸으로 펼쳐진다.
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
            if isEditing {
                HStack {
                    Text(L10n.s("한 줄 메모"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textSecondary)
                    Spacer()
                    CutMemoCounter(text: draft)
                }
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
        .padding(.horizontal, DCSpacing.m)
        .padding(.vertical, isEditing ? DCSpacing.m : 0)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.cellSurface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(isEditing ? DCColor.accentInk : Color.clear, lineWidth: 1)
        )
    }

    /// 저장된 메모 한 줄 (없으면 남기기 안내). 누르면 고치기.
    private var display: some View {
        Button {
            draft = memo ?? ""
            errorMessage = nil
            isEditing = true
            isFocused = true
        } label: {
            HStack(spacing: DCSpacing.s) {
                Image(systemName: "text.quote")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .frame(width: 20)
                if let memo {
                    Text(memo)
                        .font(DCFont.body)
                        .foregroundStyle(DCColor.textPrimary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                } else {
                    Text(L10n.s("오늘 운동 한 줄 (선택)"))
                        .font(DCFont.body)
                        .foregroundStyle(DCColor.textTertiary)
                }
                Spacer(minLength: 0)
                Image(systemName: "pencil")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
            }
            .frame(minHeight: DCLayout.compactRowHeight)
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
            CutMemoField(text: $draft, identifier: "detail.memoField", isFocused: $isFocused)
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
