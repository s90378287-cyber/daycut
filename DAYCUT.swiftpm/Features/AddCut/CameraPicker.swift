import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// 카메라로 사진 1장 또는 짧은 영상 1개를 찍는다 (시스템 카메라 화면).
struct CameraPicker: UIViewControllerRepresentable {
    /// 찍은 결과. 영상은 임시 폴더로 복사한 주소를 넘긴다. 취소하면 nil.
    let onFinish: (PickedCapture?) -> Void

    enum PickedCapture {
        case photo(UIImage)
        case video(URL)
    }

    /// 이 기기에서 카메라를 쓸 수 있는지 (시뮬레이터에서는 false)
    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        // 플래시는 끔으로 연다 (전면 · 후면 공통 설정). 카메라 화면의 번개 버튼으로 사용자가 직접 켤 수 있다.
        // sourceType 을 .camera 로 정한 뒤에 바꿔야 한다.
        picker.cameraFlashMode = .off
        picker.mediaTypes = [UTType.image.identifier, UTType.movie.identifier]
        picker.videoQuality = .typeHigh
        // 길게 찍어도 나중에 1~3초만 고른다
        picker.videoMaximumDuration = 15
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (PickedCapture?) -> Void

        init(onFinish: @escaping (PickedCapture?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let movieURL = info[.mediaURL] as? URL {
                // 카메라가 만든 파일은 곧 지워질 수 있어 임시 폴더로 옮겨 둔다
                let ext = movieURL.pathExtension.isEmpty ? "mov" : movieURL.pathExtension
                let copy = MediaTempFiles.makeURL(extension: ext)
                if (try? FileManager.default.copyItem(at: movieURL, to: copy)) != nil {
                    onFinish(.video(copy))
                } else {
                    onFinish(nil)
                }
            } else if let image = info[.originalImage] as? UIImage {
                onFinish(.photo(image))
            } else {
                onFinish(nil)
            }
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
