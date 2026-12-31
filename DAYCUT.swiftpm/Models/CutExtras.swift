import Foundation

/// 컷에 스탬프와 함께 저장하는 선택 정보 (1.2): 한 줄 메모 · Apple 건강에서 불러온 운동 데이터.
///
/// 스탬프 편집기(`StampEditorView`)에서 고치고 [저장] 할 때 스탬프 목록과 함께 넘긴다.
/// 새 컷은 `CutDraft.extras`, 이미 남긴 컷은 `CutStore.updateDetails(of:stamps:extras:)` 로 저장한다.
struct CutExtras: Equatable {
    /// 한 줄 메모 (최대 `WorkoutCut.memoLimit` 자)
    var memo: String?
    /// Apple 건강에서 고른 운동 값
    var metrics: WorkoutMetrics?
    /// 고른 건강 운동 종류로 맞춘 종목. 컷에 종목이 없을 때만 채운다 (이미 고른 종목은 바꾸지 않는다)
    var healthCategory: WorkoutCategory?

    static let empty = CutExtras()

    /// 저장할 모양: 메모는 앞뒤 공백 정리 · 80자 · 빈 글자면 nil, 운동 데이터는 빈 값이면 nil
    var cleaned: CutExtras {
        CutExtras(memo: WorkoutCut.cleanedMemo(memo), metrics: metrics?.cleaned, healthCategory: healthCategory)
    }

    /// 프레임 스탬프 데이터 행에 넣을 값 (없으면 빈 값 → 그 칸은 빠진다)
    var stampMetrics: WorkoutMetrics { metrics?.cleaned ?? .empty }

    /// 메모 스탬프(`memo.*`)에 넘길 한 줄 메모 — 편집기에서 메모를 고치면 캔버스의 메모 스탬프가 바로 바뀐다
    var stampMemo: String? { WorkoutCut.cleanedMemo(memo) }
}

/// 스탬프 편집기를 열 때의 시작 값
struct StampEditorSeed: Equatable {
    var stamps: [StampSelection]
    var extras: CutExtras

    /// 새 컷: 스탬프 없이(선택 없음) 시작한다. 같은 날 컷을 바꾸는 중이면 그날 메모 · 운동 데이터는 이어서 보여 준다
    /// (예전처럼 다시 남겨도 그날 메모 · 운동 데이터가 남는다 — 편집기에서 바로 고치거나 지울 수 있다).
    static func newCut(replacing previous: WorkoutCut?) -> StampEditorSeed {
        StampEditorSeed(stamps: [], extras: CutExtras(memo: previous?.memo, metrics: previous?.metrics))
    }

    /// 이미 남긴 컷 고치기: 저장된 스탬프 · 프레임 · 메모 · 운동 데이터 그대로
    static func editing(_ cut: WorkoutCut) -> StampEditorSeed {
        StampEditorSeed(stamps: cut.stamps, extras: CutExtras(memo: cut.memo, metrics: cut.metrics))
    }
}

extension WorkoutCut {
    /// 메모 입력칸에 들어온 글자: 최대 글자 수까지만, 줄바꿈은 빈칸으로 (한 줄 메모)
    static func limitedMemoInput(_ raw: String) -> String {
        String(raw.replacingOccurrences(of: "\n", with: " ").prefix(memoLimit))
    }
}
