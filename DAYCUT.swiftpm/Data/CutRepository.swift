import Foundation

/// 컷 기록(메타데이터)을 읽고 쓰는 저장소.
/// 화면은 이 프로토콜을 직접 알지 않고 `CutStore` 만 쓴다.
protocol CutRepository: AnyObject {
    /// 미디어 파일이 들어가는 폴더 (`Documents/cuts`)
    var rootURL: URL { get }
    func loadAll() throws -> [WorkoutCut]
    func saveAll(_ cuts: [WorkoutCut]) throws
}

extension CutRepository {
    /// "2026-12/xxx.jpg" 같은 상대 경로 → 실제 파일 주소
    func fileURL(_ relativePath: String) -> URL {
        rootURL.appendingPathComponent(relativePath, isDirectory: false)
    }
}

/// 기기 안 JSON 파일 저장소.
///
/// 폴더 구조:
/// ```
/// Documents/cuts/
///   index.json            모든 컷의 메타데이터 (날짜 · 종목 · 스탬프 · 파일 경로)
///   2026-12/              달마다 폴더
///     <id>.jpg | <id>.mp4 사진 또는 트림한 1~3초 영상 (사진첩 원본을 지워도 기록이 남도록 복사본)
///     <id>-thumb.jpg      캘린더 썸네일
/// ```
final class JSONCutRepository: CutRepository {
    /// 저장 파일 형식 버전. 형식을 바꾸면 올리고 이전 버전 읽기를 남긴다.
    static let formatVersion = 1

    let rootURL: URL
    private var indexURL: URL { rootURL.appendingPathComponent("index.json") }

    private struct IndexFile: Codable {
        var version: Int
        var cuts: [WorkoutCut]
    }

    init(rootURL: URL) throws {
        self.rootURL = rootURL
        try FileManager.default.createDirectory(at: rootURL, withIntermediateDirectories: true)
    }

    /// 앱 기본 저장소 `Documents/cuts`
    static func makeDefault() throws -> JSONCutRepository {
        let documents = try FileManager.default.url(
            for: .documentDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        return try JSONCutRepository(rootURL: documents.appendingPathComponent("cuts", isDirectory: true))
    }

    func loadAll() throws -> [WorkoutCut] {
        guard FileManager.default.fileExists(atPath: indexURL.path) else { return [] }
        let data = try Data(contentsOf: indexURL)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let file = try decoder.decode(IndexFile.self, from: data)
        return file.cuts
    }

    func saveAll(_ cuts: [WorkoutCut]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(IndexFile(version: Self.formatVersion, cuts: cuts))
        // 쓰는 도중 앱이 꺼져도 기존 파일이 깨지지 않게 통째로 바꿔 쓴다
        try data.write(to: indexURL, options: [.atomic])
    }
}
