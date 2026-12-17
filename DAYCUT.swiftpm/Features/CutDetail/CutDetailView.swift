import SwiftUI

/// 캘린더에서 기록이 있는 날을 누르면 보이는 화면: 그날의 사진 · 영상, 종목, 다시 남기기, 삭제
struct CutDetailView: View {
    @Environment(CutStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let cut: WorkoutCut
    /// "이 날 다시 남기기"
    let onRetake: () -> Void

    @State private var loopingPlayer: LoopingPlayer?
    @State private var photo: UIImage?
    @State private var confirmsDelete = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DCSpacing.l) {
                    canvas

                    VStack(alignment: .leading, spacing: DCSpacing.s) {
                        Text(StampFormat.dateLine(cut.day))
                            .font(DCFont.bodyStrong.monospacedDigit())
                            .foregroundStyle(DCColor.textPrimary)
                            .accessibilityIdentifier("detail.date")
                        HStack(spacing: DCSpacing.s) {
                            DCBadge(text: "이번 달 \(store.countInMonth(upTo: cut.day))번째", filled: false)
                            if let category = cut.category {
                                DCChip(title: category.title, symbolName: category.symbolName, isSelected: false)
                            }
                            if cut.media.kind == .video {
                                DCBadge(text: String(format: "%.1f초", cut.media.duration), filled: false)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(spacing: DCSpacing.s) {
                        Button {
                            onRetake()
                        } label: {
                            Label("이 날 다시 남기기", systemImage: "arrow.triangle.2.circlepath")
                        }
                        .buttonStyle(DCSecondaryButtonStyle())
                        .disabled(!store.canSave)
                        .accessibilityIdentifier("detail.retake")

                        Button(role: .destructive) {
                            confirmsDelete = true
                        } label: {
                            Text("삭제")
                                .font(DCFont.bodyStrong)
                                .foregroundStyle(DCColor.warning)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                        }
                        .disabled(!store.canSave)
                        .accessibilityIdentifier("detail.delete")
                    }
                }
                .padding(.horizontal, DCSpacing.screen)
                .padding(.vertical, DCSpacing.l)
            }
            .background(DCColor.background.ignoresSafeArea())
            .navigationTitle("\(cut.day.month)월 \(cut.day.day)일")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DCColor.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("닫기") { dismiss() }
                        .accessibilityIdentifier("detail.close")
                }
            }
        }
        .preferredColorScheme(.dark)
        .confirmationDialog("이 날의 컷을 삭제할까요?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("삭제", role: .destructive) { delete() }
            Button("취소", role: .cancel) {}
        } message: {
            Text("앱에 복사해 둔 사진·영상도 함께 지워져요. 사진첩 원본은 그대로예요.")
        }
        .alert("삭제하지 못했어요", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("확인", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
        .task(id: cut.id) { await loadMedia() }
        .onDisappear { loopingPlayer?.stop() }
    }

    private var canvas: some View {
        let width = DCLayout.detailCanvasHeight * DCLayout.storyAspect
        return RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
            .fill(DCColor.surface)
            .frame(width: width, height: DCLayout.detailCanvasHeight)
            .overlay {
                if let loopingPlayer {
                    PlayerLayerView(player: loopingPlayer.player)
                } else if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .frame(width: width, height: DCLayout.detailCanvasHeight)
                        .clipped()
                } else {
                    ProgressView().tint(DCColor.accent)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous))
            .accessibilityIdentifier("detail.canvas")
    }

    private func loadMedia() async {
        guard let url = store.fileURL(cut.media.filePath) else { return }
        switch cut.media.kind {
        case .video:
            let player = LoopingPlayer(url: url)
            loopingPlayer = player
            player.play()
        case .photo:
            photo = await ThumbnailLoader.shared.load(url)
        }
    }

    private func delete() {
        do {
            loopingPlayer?.stop()
            try store.delete(cut)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
