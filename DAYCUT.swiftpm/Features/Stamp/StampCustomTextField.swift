import SwiftUI

/// 한글 · ENGLISH 스탬프 문구 직접 쓰기. 비우면 스탬프 기본 문구로 돌아간다.
/// 쓴 문구는 캔버스 미리보기 · 저장 카드 · 영상 모두 같은 그리기 함수(`StampRenderer`)로 그려진다.
struct StampCustomTextField: View {
    /// 스탬프 기본 문구 (빈 칸 안내 글자)
    let placeholder: String
    @Binding var text: String
    /// 커서가 들어갔다 · 빠졌다 (편집기가 이 칸을 키보드 위로 올린다)
    var onFocusChange: (Bool) -> Void = { _ in }
    @FocusState private var isFocused: Bool

    /// 문구 칸 스크롤 위치 (`ScrollViewReader.scrollTo`)
    static let anchor = "stamp.customTextRow"

    var body: some View {
        HStack(spacing: DCSpacing.s) {
            TextField(placeholder, text: limitedText)
                .font(DCFont.body)
                .foregroundStyle(DCColor.textPrimary)
                .focused($isFocused)
                .submitLabel(.done)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .onSubmit { isFocused = false }
                .padding(.horizontal, DCSpacing.m)
                .padding(.vertical, DCSpacing.s)
                .background(
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .fill(DCColor.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                        .strokeBorder(isFocused ? DCColor.accent : DCColor.line, lineWidth: 1)
                )
                .accessibilityLabel(L10n.s("스탬프 문구"))
                .accessibilityIdentifier("stamp.customText")

            Button {
                text = ""
                isFocused = false
            } label: {
                DCChip(title: L10n.s("기본 문구로"), isSelected: false)
            }
            .buttonStyle(.plain)
            .disabled(text.isEmpty)
            .opacity(text.isEmpty ? 0.4 : 1)
            .accessibilityIdentifier("stamp.customText.reset")
        }
        .id(Self.anchor)
        .onChange(of: isFocused) { _, focused in
            onFocusChange(focused)
        }
    }

    /// 줄바꿈 없이 최대 글자 수까지만 받는다
    private var limitedText: Binding<String> {
        Binding {
            text
        } set: { newValue in
            let oneLine = newValue.replacingOccurrences(of: "\n", with: " ")
            text = String(oneLine.prefix(StampSelection.customTextLimit))
        }
    }
}
