import SwiftUI

/// 스탬프 고르기 (여러 개 붙이기)
///
/// - 탭(스티커 · 종목 · 날짜 · 한글 · ENGLISH) → 스탬프를 누를 때마다 캔버스에 하나씩 더 붙는다 (최대 `maxStamps`)
/// - 붙인 스탬프: 레이어 순서대로 번호 칩 (누르면 선택) · 맨 앞으로 · 삭제 · 모두 지우기
/// - 선택한 스탬프: 문구 직접 쓰기(한글 · ENGLISH) · 색(8색 + 직접 고르기) · 빠른 위치(네 모서리) · 크기 · 회전 되돌리기
/// - 상단 고정: 스탬프를 길게 누르거나 [상단 고정] → 그 탭 맨 앞에 (기기에 저장, 모든 컷 공통)
/// - 프레임(맨 위 줄): 화면 전체 템플릿 3종(에디토리얼 · 스포츠 데이터 · 레트로 필름) 중 하나 또는 없음.
///   한 컷에 하나, 레이어 맨 앞(맨 아래 겹)에 둔다. 지금은 누구나 고를 수 있고, 결제가 없는 동안 PRO 같은 유료 표시는 하지 않는다 (`isPro` · `FeatureFlags.proStampLock` 은 나중 잠금용).
struct StampControls: View {
    @Binding var stamps: [StampSelection]
    @Binding var selectedID: UUID?
    @Binding var group: StampPreset.Group
    let context: StampContext

    /// 상단 고정한 스탬프 id (`StampPins` 형식)
    @AppStorage(StampPins.storageKey) private var pinnedRaw = ""
    /// 스티커 탭에서 보고 있는 묶음 (기분 · 효과 · 데코)
    @State private var shelf: StickerShelf = .mood

    /// 한 컷에 붙일 수 있는 스탬프 수
    static let maxStamps = 20

    var body: some View {
        VStack(alignment: .leading, spacing: DCSpacing.l) {
            section(L10n.s("프레임"), detail: L10n.s("화면 전체 템플릿 · 한 컷에 하나")) {
                ScrollView(.horizontal) {
                    HStack(spacing: DCSpacing.s) {
                        frameButton(nil)
                        ForEach(StampFrame.allCases) { frame in
                            frameButton(frame)
                        }
                    }
                    .padding(.vertical, DCSpacing.xxs)
                }
                .scrollIndicators(.hidden)
            }

            section(L10n.s("스탬프 추가"), detail: addDetail) {
                // 탭 7개(1.3 운동 기록 · 메모 추가): 한 줄에 들어가면 한 줄, 아니면 네 개씩 두 줄, 그래도 넓으면(좁은 화면 · 영어 · 큰 글자)
                // 세 개씩 — 모든 탭이 늘 화면 안에 보인다 (UI 테스트는 세로로만 스크롤한다)
                ViewThatFits(in: .horizontal) {
                    groupTabRows(perRow: StampPreset.Group.tabs.count)
                    groupTabRows(perRow: 4)
                    groupTabRows(perRow: 3)
                }

                if group == .sticker {
                    // 상단 고정(모든 묶음 공통) → 묶음 칩(기분 · 효과 · 데코) → 고른 묶음 (기존 그래픽 스티커가 앞)
                    stickerGrid(presets.filter { isPinned($0) }, title: L10n.s("고정"))
                    shelfPicker
                    stickerGrid(presets.filter { !isPinned($0) && $0.shelf == shelf }, title: nil)
                } else if group == .sport {
                    stickerGrid(presets, title: nil)
                } else {
                    ScrollView(.horizontal) {
                        HStack(spacing: DCSpacing.s) {
                            ForEach(presets) { preset in
                                presetButton(preset, thumbnailHeight: 40)
                            }
                        }
                        .padding(.vertical, DCSpacing.xxs)
                    }
                    .scrollIndicators(.hidden)
                }
            }

            section(L10n.f("붙인 스탬프 %lld개", stamps.count), detail: stamps.isEmpty ? nil : L10n.s("미리보기에서 끌어 옮기고, 두 손가락으로 크기 · 각도를 바꿔요")) {
                layersRow
            }

            if let preset = selectedPreset, preset.allowsCustomText {
                section(L10n.s("문구"), detail: L10n.f("최대 %lld자 · 비우면 기본 문구예요", StampSelection.customTextLimit)) {
                    StampCustomTextField(placeholder: preset.text(for: context), text: customTextBinding)
                }
            }

            // 1.4: 색 · 위치는 왼쪽 작은 제목 + 한 줄 컨트롤로 (큰 제목 · 여백 없이)
            VStack(alignment: .leading, spacing: DCSpacing.m) {
                inlineRow(L10n.s("색")) {
                    StampColorRow(ink: selected?.ink) { ink in
                        updateSelected { $0.ink = ink }
                    }
                }
                .disabled(selected == nil)
                .opacity(selected == nil ? 0.4 : 1)
                if let colorDetail, selected != nil {
                    Text(colorDetail)
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                        .padding(.leading, Self.inlineTitleWidth + DCSpacing.s)
                }

                inlineRow(L10n.s("빠른 위치")) {
                    HStack(spacing: DCSpacing.s) {
                        positionSegment
                        Button {
                            updateSelected {
                                $0.scale = 1
                                $0.rotation = 0
                            }
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(DCFont.caption)
                                .foregroundStyle(DCColor.textSecondary)
                                .frame(width: 36, height: 32)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.s("크기 · 회전 처음대로"))
                        .accessibilityIdentifier("stamp.resetTransform")
                        Spacer(minLength: 0)
                    }
                }
                .disabled(selected == nil || selectedIsFrame)
                .opacity(selected == nil || selectedIsFrame ? 0.4 : 1)
                if selectedIsFrame {
                    Text(L10n.s("프레임은 늘 화면 전체예요"))
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                        .padding(.leading, Self.inlineTitleWidth + DCSpacing.s)
                }
            }
        }
        .onChange(of: selectedID) { _, _ in
            // 캔버스에서 다른 스티커를 고르면 그 스티커의 묶음을 보여 준다
            if let shelf = selectedPreset?.shelf { self.shelf = shelf }
        }
    }

    // MARK: - 붙인 스탬프 (레이어)

    private var layersRow: some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            if stamps.isEmpty {
                Text(L10n.s("아직 붙인 스탬프가 없어요. 위에서 골라 붙여 주세요"))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .accessibilityIdentifier("stamp.emptyHint")
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: DCSpacing.s) {
                        ForEach(Array(stamps.enumerated()), id: \.element.id) { index, stamp in
                            let isSelected = stamp.id == selectedID
                            Button {
                                selectedID = stamp.id
                            } label: {
                                DCChip(title: "\(index + 1) · \(title(of: stamp))", isSelected: isSelected)
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(isSelected ? .isSelected : [])
                            .accessibilityIdentifier("stamp.layer.\(index)")
                        }
                    }
                    .padding(.vertical, DCSpacing.xxs)
                }
                .scrollIndicators(.hidden)
            }

            HStack(spacing: DCSpacing.l) {
                Button {
                    bringSelectedToFront()
                } label: {
                    Label(L10n.s("맨 앞으로"), systemImage: "square.3.layers.3d.top.filled")
                        .font(DCFont.caption)
                }
                .buttonStyle(.borderless)
                // 프레임은 늘 맨 아래 겹이라 앞으로 가져오지 않는다
                .disabled(selected == nil || stamps.last?.id == selectedID || selectedIsFrame)
                .accessibilityIdentifier("stamp.bringToFront")

                Button(role: .destructive) {
                    removeSelected()
                } label: {
                    Label(L10n.s("선택 삭제"), systemImage: "trash")
                        .font(DCFont.caption)
                }
                .buttonStyle(.borderless)
                .disabled(selected == nil)
                .accessibilityIdentifier("stamp.deleteSelected")

                Button(role: .destructive) {
                    stamps.removeAll()
                    selectedID = nil
                } label: {
                    Text(L10n.s("모두 지우기"))
                        .font(DCFont.caption)
                }
                .buttonStyle(.borderless)
                .disabled(stamps.isEmpty)
                .accessibilityIdentifier("stamp.none")
            }
            .tint(DCColor.textPrimary)

            // 고른 스탬프 종류를 그 탭 맨 앞에 고정 (목록에서 길게 눌러도 된다)
            Button {
                if let preset = selectedPreset { togglePin(preset) }
            } label: {
                let pinned = selectedPreset.map { isPinned($0) } ?? false
                Label(pinned ? L10n.s("탭 상단 고정 해제") : L10n.s("탭 상단에 고정"), systemImage: pinned ? "pin.slash" : "pin")
                    .font(DCFont.caption)
            }
            .buttonStyle(.borderless)
            .tint(DCColor.textPrimary)
            .disabled(selectedPreset == nil)
            .accessibilityIdentifier("stamp.pinSelected")
        }
    }

    // MARK: - 선택 · 바꾸기

    private var selected: StampSelection? {
        stamps.first { $0.id == selectedID }
    }

    private var selectedPreset: StampPreset? {
        selected.flatMap { StampPreset.preset(id: $0.presetID) }
    }

    /// 프레임(화면 전체 템플릿)은 개수에 세지 않는다
    private var isFull: Bool { stamps.filter { !StampRenderer.isFrame($0) }.count >= Self.maxStamps }

    /// 색 칩 옆 안내: 그래픽 스티커는 그림 색은 그대로 테두리만, 두들은 채움 색은 그대로 테두리 선만 바뀐다
    private var colorDetail: String? {
        guard let preset = selectedPreset else { return nil }
        if preset.frame != nil { return L10n.s("프레임 글자 · 선 색이 바뀌어요 (포인트 색은 그대로)") }
        if case .graphic = preset.content { return L10n.s("그래픽 스티커는 테두리 색만 바뀌어요") }
        if case .doodle(let doodle) = preset.content {
            if doodle.shelf == .blob { return L10n.s("블롭은 색 · 표정이 그대로예요") }
            if doodle.isListed { return L10n.s("채움 색은 그대로, 테두리 색이 바뀌어요") }
        }
        return nil
    }

    private var customTextBinding: Binding<String> {
        Binding {
            selected?.customText ?? ""
        } set: { text in
            updateSelected { $0.customText = text.isEmpty ? nil : text }
        }
    }

    // MARK: - 프레임

    private var selectedIsFrame: Bool { selectedPreset?.frame != nil }

    /// 지금 컷에 붙은 프레임 (없으면 nil)
    private var currentFrame: StampFrame? {
        stamps.lazy.compactMap { StampFrame(presetID: $0.presetID) }.first
    }

    /// 프레임 바꾸기: 붙어 있던 프레임을 빼고 새 프레임을 레이어 맨 앞(맨 아래 겹)에 넣는다. 색은 이전 프레임을 따른다.
    /// nil 이면 프레임만 뺀다. 프레임은 스탬프 수 제한(`maxStamps`)과 상관없이 하나 붙일 수 있다.
    private func applyFrame(_ frame: StampFrame?) {
        let previous = stamps.first(where: StampRenderer.isFrame)
        stamps.removeAll(where: StampRenderer.isFrame)
        guard let frame else {
            if let previous, previous.id == selectedID { selectedID = stamps.last?.id }
            return
        }
        var stamp = StampSelection(presetID: frame.presetID, tone: .white, position: .topLeading)
        if let previous { stamp.ink = previous.ink }
        stamps.insert(stamp, at: 0)
        selectedID = stamp.id
    }

    /// 프레임 타일: 9:16 작은 미리보기 + 이름 · 설명. nil = 프레임 없음. (PRO 표시는 하지 않는다 — 인앱 결제 전)
    private func frameButton(_ frame: StampFrame?) -> some View {
        let isSelected = currentFrame == frame
        return Button {
            applyFrame(frame)
        } label: {
            VStack(spacing: DCSpacing.xxs) {
                Group {
                    if let frame {
                        Image(uiImage: StickerThumbnails.frameImage(frame, context: context, height: Self.frameTileHeight))
                            .resizable()
                    } else {
                        Image(systemName: "rectangle.slash")
                            .font(DCFont.bodyStrong)
                            .foregroundStyle(DCColor.textTertiary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(DCColor.background)
                    }
                }
                .frame(width: Self.frameTileHeight * 9 / 16, height: Self.frameTileHeight)
                .clipShape(RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous))
                Text(frame?.title ?? L10n.s("없음"))
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(frame?.detail ?? " ")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(width: Self.frameTileWidth)
            .padding(DCSpacing.s)
            .background(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .fill(DCColor.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                    .strokeBorder(isSelected ? DCColor.accent : DCColor.line, lineWidth: isSelected ? 3 : 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(frame.map { "\($0.title), \($0.detail)" } ?? L10n.s("프레임 없음"))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(frame.map { "stamp.preset.\($0.presetID)" } ?? "stamp.frame.none")
    }

    // 4칸(없음 + 3종)이 iPhone 세로 화면 한 줄에 다 보이는 크기
    private static let frameTileHeight: CGFloat = 104
    private static let frameTileWidth: CGFloat = 64

    // MARK: - 상단 고정

    private var pinnedIDs: [String] { StampPins.ids(from: pinnedRaw) }

    private func isPinned(_ preset: StampPreset) -> Bool {
        pinnedIDs.contains(preset.id)
    }

    private func togglePin(_ preset: StampPreset) {
        pinnedRaw = StampPins.toggling(preset.id, in: pinnedRaw)
    }

    private func updateSelected(_ change: (inout StampSelection) -> Void) {
        guard let index = stamps.firstIndex(where: { $0.id == selectedID }) else { return }
        change(&stamps[index])
    }

    private func groupTabRows(perRow: Int) -> some View {
        let tabs = StampPreset.Group.tabs
        let rows = stride(from: 0, to: tabs.count, by: max(perRow, 1)).map { Array(tabs[$0..<min($0 + max(perRow, 1), tabs.count)]) }
        return VStack(alignment: .leading, spacing: DCSpacing.s) {
            ForEach(rows, id: \.first) { row in
                groupTabRow(row)
            }
        }
    }

    private func groupTabRow(_ items: [StampPreset.Group]) -> some View {
        HStack(spacing: DCSpacing.xs) {
            ForEach(items) { item in
                Button {
                    group = item
                } label: {
                    DCUnderlineTab(title: item.title, isSelected: group == item)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(group == item ? .isSelected : [])
                .accessibilityIdentifier("stamp.group.\(item.rawValue)")
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func title(of stamp: StampSelection) -> String {
        StampPreset.preset(id: stamp.presetID)?.text(for: context, custom: stamp.customText) ?? stamp.presetID
    }

    /// 새 스탬프 자리의 가로 비킴 (첫 자리는 정가운데, 그다음은 좌우로 번갈아)
    private static let addOffsetsX: [Double] = [0, -0.06, 0.06, -0.03, 0.03]

    /// 날짜 탭에서 날짜 스탬프를 고른 상태면 새로 붙이지 않고 그 스탬프를 누른 날짜 양식으로 바꾼다
    private var replacesSelectedDate: Bool {
        group == .dateSport && selected.flatMap { StampPreset.preset(id: $0.presetID) }?.group == .dateSport
    }

    private var addDetail: String {
        if replacesSelectedDate { return L10n.s("고른 날짜 스탬프가 누른 양식으로 바뀌어요") }
        return isFull ? L10n.f("최대 %lld개까지 붙일 수 있어요", Self.maxStamps) : L10n.s("누를 때마다 하나씩 더 붙어요")
    }

    /// 스탬프를 붙인다. 색 · 글자 정렬은 지금 고른 스탬프를 따르고, 자리는 가운데(0.5, 0.42)부터
    /// 조금씩 비켜 아래로 놓는 다섯 자리 중 아직 비어 있는 첫 자리 (겹쳐 쌓여도 보이게).
    /// 새 컷에 미리 올라온 왼쪽 아래 날짜 스탬프는 이 자리들과 겹치지 않으므로 처음 붙이는 스탬프는 가운데에 온다.
    /// 날짜 탭에서 날짜 스탬프를 고른 상태면 그 스탬프의 양식만 바꾼다 (자리 · 크기 · 회전 · 색 그대로).
    private func add(_ preset: StampPreset) {
        if replacesSelectedDate, preset.group == .dateSport {
            updateSelected { $0.presetID = preset.id }
            return
        }
        guard !isFull else { return }
        var stamp = StampSelection.selecting(preset, from: selected)
        let slots = Self.addOffsetsX.indices.map { step in (x: 0.5 + Self.addOffsetsX[step], y: 0.42 + Double(step) * 0.05) }
        let isTaken: ((x: Double, y: Double)) -> Bool = { slot in
            stamps.contains { abs(($0.x ?? -1) - slot.x) < 0.01 && abs(($0.y ?? -1) - slot.y) < 0.01 }
        }
        let slot = slots.first { !isTaken($0) } ?? slots[stamps.count % slots.count]
        stamp.x = slot.x
        stamp.y = slot.y
        stamps.append(stamp)
        selectedID = stamp.id
    }

    private func removeSelected() {
        guard let index = stamps.firstIndex(where: { $0.id == selectedID }) else { return }
        stamps.remove(at: index)
        selectedID = stamps.isEmpty ? nil : stamps[min(max(index - 1, 0), stamps.count - 1)].id
    }

    private func bringSelectedToFront() {
        guard let index = stamps.firstIndex(where: { $0.id == selectedID }) else { return }
        stamps.append(stamps.remove(at: index))
    }

    /// 모서리 빠른 위치: 글자 정렬도 그 모서리 쪽으로 맞추고, 지금 크기 그대로 모서리 여백 안쪽에 붙인다
    private func moveSelected(to position: StampSelection.Position) {
        updateSelected { stamp in
            stamp.position = position
            if let center = StampRenderer.normalizedCornerCenter(position, for: stamp, context: context) {
                stamp.x = Double(center.x)
                stamp.y = Double(center.y)
            }
        }
    }

    private func isAtCorner(_ position: StampSelection.Position) -> Bool {
        guard let stamp = selected, stamp.position == position, let x = stamp.x, let y = stamp.y,
              let corner = StampRenderer.normalizedCornerCenter(position, for: stamp, context: context) else { return false }
        return abs(Double(corner.x) - x) < 0.005 && abs(Double(corner.y) - y) < 0.005
    }

    // MARK: - 목록

    private var presets: [StampPreset] {
        StampPreset.listed(in: group, selectedID: selected?.presetID, category: context.category, pinned: pinnedIDs)
    }

    /// 칩 그림용: 운동 기록 · 메모 스탬프에 값이 없으면 같은 양식을 흐린 자리표시로 그린다
    private var chipContext: StampContext {
        var chip = context
        chip.metricsHint = .sample
        chip.memoHint = .sample
        return chip
    }

    /// 칩 그림은 칩 바탕에서 잘 보이는 색으로 그린다 (다크 → 화이트, 라이트 → 블랙).
    /// 실제로 고른 색은 위 캔버스 미리보기에 그대로 보인다.
    private var thumbnailTone: StampSelection.Tone {
        DCColor.colorScheme == .dark ? .white : .black
    }

    /// 글자 스탬프는 글자 칩, 스티커는 작은 그림 타일. 선택 표시 = 지금 고른 스탬프의 종류.
    private func presetButton(_ preset: StampPreset, thumbnailHeight: CGFloat) -> some View {
        let isSelected = selected?.presetID == preset.id
        let pinned = isPinned(preset)
        let title = preset.text(for: context)
        return Button {
            add(preset)
        } label: {
            if preset.isSticker {
                StickerTile(
                    image: StickerThumbnails.image(for: preset, context: context, tone: thumbnailTone, height: thumbnailHeight),
                    height: thumbnailHeight,
                    caption: preset.group == .sport ? title : nil,
                    isSelected: isSelected
                )
            } else if preset.group == .dateSport {
                // 날짜만 · 날짜 + 종목은 같은 날짜 글자라 글자 칩으로는 구분이 안 된다 → 실제 양식 그림 + 이름표
                StickerTile(
                    image: StickerThumbnails.blockImage(for: preset, context: context, tone: thumbnailTone, height: thumbnailHeight),
                    height: thumbnailHeight,
                    caption: preset.showsSportIcon ? L10n.s("날짜 + 종목") : L10n.s("날짜만"),
                    isSelected: isSelected
                )
            } else if let style = preset.metricsStyle {
                // 운동 기록: 불러온 값으로 그린 실제 양식 (값이 없으면 같은 양식을 흐린 `--` 자리표시로) + 양식 이름표
                StickerTile(
                    image: StickerThumbnails.blockImage(for: preset, context: chipContext, tone: thumbnailTone, height: thumbnailHeight),
                    height: thumbnailHeight,
                    caption: style.title,
                    maxImageWidth: thumbnailHeight * 3.2,
                    isSelected: isSelected
                )
            } else if let style = preset.memoStyle {
                // 메모: 지금 메모로 그린 실제 양식 (메모가 없으면 흐린 "오늘의 한 줄") + 양식 이름표
                StickerTile(
                    image: StickerThumbnails.blockImage(for: preset, context: chipContext, tone: thumbnailTone, height: thumbnailHeight),
                    height: thumbnailHeight,
                    caption: style.title,
                    maxImageWidth: thumbnailHeight * 3.2,
                    isSelected: isSelected
                )
            } else {
                DCChip(title: title, symbolName: pinned ? "pin.fill" : nil, isSelected: isSelected)
            }
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            // 스티커 타일의 상단 고정 표시 (글자 칩은 칩 안에 핀 아이콘)
            if pinned, preset.isSticker || preset.group == .dateSport || preset.group == .metrics || preset.group == .memo {
                Image(systemName: "pin.fill")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.accent)
                    .padding(DCSpacing.xs)
                    .accessibilityHidden(true)
            }
        }
        .contextMenu {
            Button {
                togglePin(preset)
            } label: {
                Label(pinned ? L10n.s("고정 해제") : L10n.s("상단 고정"), systemImage: pinned ? "pin.slash" : "pin")
            }
        }
        .disabled(isFull && !(replacesSelectedDate && preset.group == .dateSport))
        .accessibilityLabel(title)
        .accessibilityValue(pinned ? L10n.s("상단 고정") : "")
        .accessibilityHint(L10n.s("눌러서 붙이기"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("stamp.preset.\(preset.id)")
    }

    /// 스티커 탭 묶음 칩: 기분 · 블롭 · 효과 · 데코 (식별자 `stamp.shelf.<rawValue>`)
    private var shelfPicker: some View {
        HStack(spacing: DCSpacing.xs) {
            ForEach(StickerShelf.allCases) { item in
                Button {
                    shelf = item
                } label: {
                    DCUnderlineTab(title: item.title, isSelected: shelf == item, compact: true)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(shelf == item ? .isSelected : [])
                .accessibilityIdentifier("stamp.shelf.\(item.rawValue)")
            }
        }
    }

    private func stickerGrid(_ items: [StampPreset], title: String?) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.xs) {
            if let title, !items.isEmpty {
                Text(title)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .accessibilityAddTraits(.isHeader)
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: DCSpacing.s)], spacing: DCSpacing.s) {
                ForEach(items) { preset in
                    presetButton(preset, thumbnailHeight: 56)
                }
            }
        }
    }

    private func section<Content: View>(_ title: String, detail: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: DCSpacing.s) {
            HStack(alignment: .firstTextBaseline, spacing: DCSpacing.s) {
                Text(title)
                    .font(DCFont.bodyStrong)
                    .foregroundStyle(DCColor.textPrimary)
                if let detail {
                    Text(detail)
                        .font(DCFont.caption)
                        .foregroundStyle(DCColor.textTertiary)
                        .lineLimit(2)
                }
            }
            content()
        }
    }

    /// 색 · 위치 줄 왼쪽 제목 폭
    private static let inlineTitleWidth: CGFloat = 52

    /// 왼쪽 작은 제목 + 오른쪽 컨트롤 한 줄
    private func inlineRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(alignment: .center, spacing: DCSpacing.s) {
            Text(title)
                .font(DCFont.caption)
                .foregroundStyle(DCColor.textSecondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(width: Self.inlineTitleWidth, alignment: .leading)
            content()
        }
    }

    /// 빠른 위치: 네 모서리 아이콘을 한 덩어리 세그먼트로 (고른 칸만 포인트 색)
    private var positionSegment: some View {
        HStack(spacing: 0) {
            ForEach(StampSelection.Position.allCases) { position in
                let isSelected = isAtCorner(position)
                Button {
                    moveSelected(to: position)
                } label: {
                    Image(systemName: symbol(for: position))
                        .font(DCFont.caption.weight(.semibold))
                        .foregroundStyle(isSelected ? DCColor.onAccent : DCColor.textPrimary)
                        .frame(width: 40, height: 32)
                        .background(
                            RoundedRectangle(cornerRadius: DCRadius.cell, style: .continuous)
                                .fill(isSelected ? DCColor.accent : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(label(for: position))
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("stamp.position.\(position.rawValue)")
            }
        }
        .padding(DCSpacing.xxs)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.cell + 2, style: .continuous)
                .fill(DCColor.surface)
        )
    }

    private func symbol(for position: StampSelection.Position) -> String {
        switch position {
        case .topLeading: return "arrow.up.left"
        case .topTrailing: return "arrow.up.right"
        case .bottomLeading: return "arrow.down.left"
        case .bottomTrailing: return "arrow.down.right"
        }
    }

    private func label(for position: StampSelection.Position) -> String {
        switch position {
        case .topLeading: return L10n.s("왼쪽 위")
        case .topTrailing: return L10n.s("오른쪽 위")
        case .bottomLeading: return L10n.s("왼쪽 아래")
        case .bottomTrailing: return L10n.s("오른쪽 아래")
        }
    }
}

/// 스티커 고르기 타일 (선택되면 포인트 색 테두리).
/// 종목 스티커는 그림에 글자가 없어서 타일 아래에 작은 이름표(caption)를 단다.
private struct StickerTile: View {
    let image: UIImage?
    let height: CGFloat
    var caption: String? = nil
    /// 그림 폭 상한 (아주 넓은 글자 양식 — 운동 기록 한 줄 — 이 칸을 넘지 않게). nil 이면 그림 비율 그대로.
    var maxImageWidth: CGFloat? = nil
    let isSelected: Bool

    var body: some View {
        VStack(spacing: DCSpacing.xxs) {
            Group {
                if let image {
                    if let maxImageWidth, image.size.height > 0 {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(width: min(maxImageWidth, image.size.width * height / image.size.height))
                    } else {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                    }
                } else {
                    Color.clear
                }
            }
            .frame(height: height)
            if let caption {
                Text(caption)
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .frame(minWidth: height)
        .padding(DCSpacing.s)
        .background(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .fill(DCColor.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DCRadius.card, style: .continuous)
                .strokeBorder(isSelected ? DCColor.accent : DCColor.line, lineWidth: isSelected ? 3 : 1)
        )
    }
}

/// 스티커 칩 그림 캐시 (같은 그림을 화면이 바뀔 때마다 다시 그리지 않는다)
@MainActor
enum StickerThumbnails {
    private static let cache = NSCache<NSString, UIImage>()

    static func image(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone, height: CGFloat) -> UIImage? {
        let key = "\(preset.id)|\(tone.rawValue)|\(preset.text(for: context))|\(Int(height))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = StampRenderer.thumbnail(for: preset, context: context, tone: tone, height: height) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    /// 글자 스탬프(날짜만 · 날짜 + 종목)의 실제 양식 그림
    static func blockImage(for preset: StampPreset, context: StampContext, tone: StampSelection.Tone, height: CGFloat) -> UIImage? {
        let key = "block|\(preset.id)|\(tone.rawValue)|\(preset.text(for: context))|\(context.category?.rawValue ?? "-")|\(context.metricsHint)|\(context.memo ?? "-")|\(context.memoHint)|\(Int(height))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        guard let image = StampRenderer.blockThumbnail(for: preset, context: context, tone: tone, height: height) else { return nil }
        cache.setObject(image, forKey: key)
        return image
    }

    /// 프레임 타일 그림 (9:16 작은 카드 위 프레임)
    static func frameImage(_ frame: StampFrame, context: StampContext, height: CGFloat) -> UIImage {
        let key = "frame|\(frame.rawValue)|\(context.day.key)|\(context.countInMonth)|\(context.category?.rawValue ?? "-")|\(context.time.map { "\(Int($0.timeIntervalSince1970 / 60))" } ?? "-")|\(context.metrics.hashValue)|\(Int(height))" as NSString
        if let cached = cache.object(forKey: key) { return cached }
        let image = StampRenderer.frameThumbnail(frame, context: context, height: height)
        cache.setObject(image, forKey: key)
        return image
    }
}
