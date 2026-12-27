import Foundation

/// 하루의 운동 기록 한 컷 (사진 1장 또는 1~3초 영상 1개).
///
/// 저장 파일(`Documents/cuts/index.json`)에 그대로 들어가므로
/// 속성 이름·타입을 바꿀 때는 기존 사용자 파일을 읽을 수 있는지 먼저 확인한다.
/// 하루에 한 컷만 둔다. 같은 날 다시 남기면 이전 컷을 바꾼다.
struct WorkoutCut: Identifiable, Codable, Hashable {
    var id: UUID
    /// 기록한 날
    var day: CutDay
    var media: CutMedia
    /// 운동 종목 (선택)
    var category: WorkoutCategory?
    /// 붙인 스탬프 · 스티커 (배열 순서 = 레이어 순서, 앞이 아래 · 뒤가 위). 없으면 빈 배열.
    ///
    /// 예전 파일은 `stamp`(1개)로 저장돼 있다 → 읽을 때 1개짜리 배열로 바꾼다. 새로 쓸 때는 `stamps` 만 쓴다.
    var stamps: [StampSelection]
    /// 한 줄 메모 (컷 상세에서 쓴다, 선택). 1.1 에서 추가 — 예전 파일에는 없고 그대로 읽힌다.
    /// 카드 · 월간 영상에는 그리지 않는다. 저장은 `CutStore.updateMemo` 로만 (다듬기 · 길이 제한).
    var memo: String?
    /// Apple 건강에서 불러온 운동 데이터 (운동 시간 · 활동 칼로리 · 평균 심박, 선택). 1.2 에서 추가 — 예전 파일에는 없고 그대로 읽힌다.
    /// 프레임 스탬프(스포츠 데이터)와 컷 상세 한 줄에 쓴다. 저장은 `CutStore.updateHealthMetrics` 로만.
    var metrics: WorkoutMetrics?
    var createdAt: Date
    var updatedAt: Date

    /// 한 줄 메모 최대 글자 수
    static let memoLimit = 80

    /// 메모를 앞뒤 공백 없이 · 최대 글자 수까지로 다듬는다. 남는 글자가 없으면 nil.
    static func cleanedMemo(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(memoLimit)).trimmingCharacters(in: .whitespacesAndNewlines)
    }

    init(
        id: UUID = UUID(),
        day: CutDay,
        media: CutMedia,
        category: WorkoutCategory? = nil,
        stamps: [StampSelection] = [],
        memo: String? = nil,
        metrics: WorkoutMetrics? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.day = day
        self.media = media
        self.category = category
        self.stamps = stamps
        self.memo = memo
        self.metrics = metrics
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, day, media, category, stamps, memo, metrics, createdAt, updatedAt
        /// 예전 단일 스탬프 (읽기 전용)
        case stamp
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        day = try container.decode(CutDay.self, forKey: .day)
        media = try container.decode(CutMedia.self, forKey: .media)
        category = try container.decodeIfPresent(WorkoutCategory.self, forKey: .category)
        if let list = try container.decodeIfPresent([StampSelection].self, forKey: .stamps) {
            stamps = list
        } else if let single = try container.decodeIfPresent(StampSelection.self, forKey: .stamp) {
            stamps = [single]
        } else {
            stamps = []
        }
        // 1.1 이전 파일에는 없다. 모르는 형식이면 메모만 비우고 컷은 읽는다.
        memo = (try? container.decodeIfPresent(String.self, forKey: .memo)).flatMap { $0 }
        // 1.2 이전 파일에는 없다. 모르는 형식이면 운동 데이터만 비우고 컷은 읽는다.
        metrics = (try? container.decodeIfPresent(WorkoutMetrics.self, forKey: .metrics)).flatMap { $0 }?.cleaned
        createdAt = try container.decode(Date.self, forKey: .createdAt)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(day, forKey: .day)
        try container.encode(media, forKey: .media)
        try container.encodeIfPresent(category, forKey: .category)
        try container.encode(stamps, forKey: .stamps)
        try container.encodeIfPresent(memo, forKey: .memo)
        try container.encodeIfPresent(metrics?.cleaned, forKey: .metrics)
        try container.encode(createdAt, forKey: .createdAt)
        try container.encode(updatedAt, forKey: .updatedAt)
    }
}

/// 컷에 담긴 사진 · 영상 파일 정보. 경로는 `Documents/cuts/` 기준 상대 경로다.
struct CutMedia: Codable, Hashable {
    enum Kind: String, Codable {
        case photo
        case video
    }

    var kind: Kind
    /// 예) "2026-12/1F2E….jpg", "2026-12/1F2E….mp4"
    var filePath: String
    /// 캘린더 썸네일 (사진 축소본 또는 영상 첫 프레임). 예) "2026-12/1F2E…-thumb.jpg"
    var thumbnailPath: String
    /// 영상 길이(초). 사진은 0.
    var duration: Double
    /// 영상에 소리 트랙이 있는지 (월간 영상의 "원본 현장 소리" 옵션에 쓴다)
    var hasAudio: Bool
    /// 원본의 가로·세로 픽셀 (회전 반영 후)
    var pixelWidth: Int
    var pixelHeight: Int
}

/// 월간 결산 영상의 오디오 선택. 내장 BGM 은 넣지 않는다 (저작권 방침).
enum RecapAudioMode: String, Codable, CaseIterable, Identifiable {
    /// 각 영상 컷의 현장 소리를 그대로 쓴다 (사진 컷 구간은 무음)
    case original
    /// 소리 없이 내보낸다
    case muted

    var id: String { rawValue }

    var title: String {
        switch self {
        case .original: return L10n.s("원본 현장 소리")
        case .muted: return L10n.s("무음")
        }
    }
}
