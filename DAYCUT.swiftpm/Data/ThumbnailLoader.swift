import UIKit

/// 캘린더 썸네일을 파일에서 읽어 메모리에 잠시 담아 둔다.
final class ThumbnailLoader {
    static let shared = ThumbnailLoader()

    private let cache = NSCache<NSURL, UIImage>()

    private init() {
        cache.countLimit = 120
    }

    func cached(_ url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    /// 파일 읽기는 메인 스레드 밖에서 한다.
    func load(_ url: URL) async -> UIImage? {
        if let image = cached(url) { return image }
        let image = await Task.detached(priority: .userInitiated) { () -> UIImage? in
            guard let data = try? Data(contentsOf: url) else { return nil }
            return UIImage(data: data)
        }.value
        if let image { cache.setObject(image, forKey: url as NSURL) }
        return image
    }
}
