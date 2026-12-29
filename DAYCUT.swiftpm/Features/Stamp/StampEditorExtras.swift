import SwiftUI

/// 스탬프 편집기 아래쪽 (스탬프 고르기 칸 밑, 저장 버튼 위): 한 줄 메모 + Apple 건강에서 운동 불러오기 (1.2).
///
/// - 여기서 바꾼 값은 편집 중인 값(`extras`)만 바꾼다. 편집기의 [저장] 때 스탬프와 함께 컷에 저장된다.
/// - 운동을 불러오면 편집기 캔버스의 데이터 프레임(스포츠 데이터 등)에 바로 보인다 (`StampEditorView.liveContext`).
/// - 권한은 [Apple 건강에서 운동 불러오기]를 눌렀을 때만 묻는다 (`CutHealthCard` 그대로).
struct StampEditorExtras: View {
    @Binding var extras: CutExtras
    let day: CutDay
    /// 운동을 가까운 순으로 고를 기준 시각 (컷 기록 시각)
    let referenceTime: Date?

    /// 한 줄 메모 입력 시트를 열었는지
    @State private var isEditingMemo = false

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            memoCard
            CutHealthCard(
                day: day,
                referenceTime: referenceTime,
                metrics: extras.metrics?.cleaned,
                idPrefix: "stamp",
                note: L10n.s("불러온 운동 기록은 데이터를 보여 주는 프레임에 바로 들어가요"),
                onImport: { candidate in
                    extras.metrics = candidate.metrics.cleaned
                    extras.healthCategory = candidate.category
                },
                onClear: {
                    extras.metrics = nil
                    extras.healthCategory = nil
                }
            )
        }
    }

    /// 한 줄 메모 카드: 지금 메모(없으면 안내)를 보여 주고, 누르면 입력 시트를 연다.
    /// 편집기 안에서 바로 입력하면 키보드가 고르기 칸을 덮고, 키보드에 맞춰 편집기를 다시 배치하면 느린 기기에서
    /// 화면 스레드가 멈출 수 있다 → 입력은 키보드 바로 위에 뜨는 작은 시트에서 한다 (편집기 배치는 그대로).
    private var memoCard: some View {
        Button {
            isEditingMemo = true
        } label: {
            VStack(alignment: .leading, spacing: DCSpacing.s) {
                HStack {
                    Text(L10n.s("한 줄 메모"))
                        .font(DCFont.bodyStrong)
                        .foregroundStyle(DCColor.textPrimary)
                    Spacer()
                    CutMemoCounter(text: extras.memo ?? "")
                }
                HStack(alignment: .top, spacing: DCSpacing.s) {
                    if let memo = extras.memo {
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
            }
            .padding(DCSpacing.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .fill(DCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .strokeBorder(DCColor.line, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(extras.memo.map { L10n.f("한 줄 메모: %@", $0) } ?? L10n.s("한 줄 메모 남기기"))
        .accessibilityHint(L10n.s("눌러서 고쳐요"))
        .accessibilityIdentifier("stamp.memo")
        .sheet(isPresented: $isEditingMemo) {
            ThemedRoot {
                StampMemoSheet(initial: extras.memo ?? "") { text in
                    extras.memo = text.isEmpty ? nil : text
                }
            }
        }
    }
}

/// 한 줄 메모 입력 시트 (스탬프 편집기). [완료] 를 눌러야 편집 중인 값에 들어가고, 컷 저장은 편집기의 [저장] 때 한다.
/// 접근성 ID: `stamp.memoField` · `stamp.memoCancel` · `stamp.memoDone`
private struct StampMemoSheet: View {
    let onDone: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: String
    @FocusState private var isFocused: Bool

    init(initial: String, onDone: @escaping (String) -> Void) {
        self.onDone = onDone
        _draft = State(initialValue: initial)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.m) {
            HStack {
                Button(L10n.s("취소")) { dismiss() }
                    .foregroundStyle(DCColor.textSecondary)
                    .accessibilityIdentifier("stamp.memoCancel")
                Spacer()
                Text(L10n.s("한 줄 메모"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                Button(L10n.s("완료")) { finish() }
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.accentInk)
                    .accessibilityIdentifier("stamp.memoDone")
            }
            CutMemoField(text: $draft, identifier: "stamp.memoField", isFocused: $isFocused)
            HStack {
                Spacer()
                CutMemoCounter(text: draft)
            }
            Spacer(minLength: 0)
        }
        .padding(DCSpacing.screen)
        .background(DCColor.background.ignoresSafeArea())
        .presentationDetents([.height(240)])
        .presentationDragIndicator(.visible)
        .task {
            // 시트가 다 올라온 뒤 커서를 넣는다 (바로 넣으면 키보드가 시트 애니메이션과 겹쳐 빠질 수 있다)
            try? await Task.sleep(for: .milliseconds(400))
            isFocused = true
        }
    }

    private func finish() {
        onDone(WorkoutCut.cleanedMemo(draft) ?? "")
        dismiss()
    }
}
