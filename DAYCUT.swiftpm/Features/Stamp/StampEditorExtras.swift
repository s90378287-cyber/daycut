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
    /// 메모 칸에 커서가 들어갔다 · 빠졌다 (편집기가 메모 칸을 키보드 위로 올린다)
    var onMemoFocusChange: (Bool) -> Void = { _ in }

    /// 메모 카드 스크롤 위치 (`ScrollViewReader.scrollTo`)
    static let memoAnchor = "stamp.memoCard"

    @FocusState private var memoFocused: Bool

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

    private var memoCard: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack {
                Text(L10n.s("한 줄 메모"))
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                Spacer()
                CutMemoCounter(text: extras.memo ?? "")
            }
            CutMemoField(text: memoText, identifier: "stamp.memoField", isFocused: $memoFocused, wraps: false)
        }
        .padding(DCSpacing.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(memoFocused ? DCColor.accentInk : DCColor.line, lineWidth: 1)
        )
        .id(Self.memoAnchor)
        .onChange(of: memoFocused) { _, focused in
            onMemoFocusChange(focused)
        }
    }

    private var memoText: Binding<String> {
        Binding {
            extras.memo ?? ""
        } set: { newValue in
            extras.memo = newValue.isEmpty ? nil : newValue
        }
    }
}
