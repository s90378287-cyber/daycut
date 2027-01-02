import Foundation

/// 스탬프 편집기 '스탬프 추가' 탭 5개 (한 줄): 날짜 · 문구 · 운동 기록 · 메모 · 스티커.
///
/// 프리셋 묶음(`StampPreset.Group`)과 따로 둔 화면용 구분이다. 묶음 · 프리셋 id · 저장 파일 · 그리기는 그대로다.
/// - 문구 = ENGLISH + 한글 프리셋을 한 줄에 (영문 → 한글 순)
/// - 종목 그림 스티커(`.sport`)는 탭에 없다. 이미 붙인 종목 스티커는 캔버스 · 저장 · 내보내기에서 그대로 그리고,
///   그 컷을 열면 날짜 탭으로 시작한다.
/// - 프레임은 탭이 아니라 편집기 맨 위 프레임 줄에 따로 있다.
/// rawValue 는 화면 식별자(`stamp.group.<rawValue>`)에 쓰인다. 날짜 · 운동 기록 · 메모 · 스티커는 예전 묶음 탭과 같은 id.
enum StampEditorTab: String, CaseIterable, Identifiable {
    case dateSport
    case phrase
    case metrics
    case memo
    case sticker

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dateSport: return L10n.s("날짜")
        case .phrase: return L10n.s("문구")
        case .metrics: return L10n.s("운동 기록")
        case .memo: return L10n.s("메모")
        case .sticker: return L10n.s("스티커")
        }
    }

    /// 이 탭에 보이는 프리셋 묶음 (보이는 순서)
    var groups: [StampPreset.Group] {
        switch self {
        case .dateSport: return [.dateSport]
        case .phrase: return [.english, .korean]
        case .metrics: return [.metrics]
        case .memo: return [.memo]
        case .sticker: return [.sticker]
        }
    }

    /// 프리셋 묶음이 들어 있는 탭. 탭에 없는 종목 스티커(`.sport`)는 날짜 탭, 프레임은 탭 없음(nil).
    init?(group: StampPreset.Group) {
        switch group {
        case .dateSport, .sport: self = .dateSport
        case .english, .korean: self = .phrase
        case .metrics: self = .metrics
        case .memo: self = .memo
        case .sticker: self = .sticker
        case .frame: return nil
        }
    }

    /// 이 탭의 프리셋 목록 (묶음마다 `StampPreset.listed` 규칙 그대로 — 상단 고정이 묶음 맨 앞)
    func presets(selectedID: String?, category: WorkoutCategory?, pinned: [String] = []) -> [StampPreset] {
        groups.flatMap { StampPreset.listed(in: $0, selectedID: selectedID, category: category, pinned: pinned) }
    }
}
