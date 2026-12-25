import Foundation
import Photos

/// 9:16 카드 · 월간 영상을 사진 앱에 저장한다 (추가 전용 권한).
enum PhotoLibrarySaver {
    enum SaveError: LocalizedError {
        case notAllowed

        var errorDescription: String? {
            switch self {
            case .notAllowed:
                return L10n.s("사진 앱에 저장할 권한이 없어요. 설정 > DAYCUT > 사진에서 '사진 추가만'을 허용해 주세요.")
            }
        }
    }

    static func save(_ fileURL: URL, isVideo: Bool) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else { throw SaveError.notAllowed }
        try await PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: isVideo ? .video : .photo, fileURL: fileURL, options: nil)
        }
    }
}
