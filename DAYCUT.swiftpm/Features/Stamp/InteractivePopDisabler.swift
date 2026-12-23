import SwiftUI
import UIKit

/// 이 화면이 보이는 동안 내비게이션의 스와이프 뒤로가기(`interactivePopGestureRecognizer`)를 끈다.
/// 스탬프 편집 중 왼쪽 끝 스탬프를 옮기다 뒤로가기가 먹어 편집 내용이 확인 없이 사라지는 것을 막는다.
/// 화면을 떠나면 원래 상태로 되돌린다.
struct InteractivePopDisabler: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller {
        Controller()
    }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.disable()
    }

    final class Controller: UIViewController {
        private weak var recognizer: UIGestureRecognizer?
        private var wasEnabled = true

        override func viewDidLoad() {
            super.viewDidLoad()
            view.isUserInteractionEnabled = false
            view.backgroundColor = .clear
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            if parent != nil { disable() }
        }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            disable()
        }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            disable()
        }

        override func viewWillDisappear(_ animated: Bool) {
            super.viewWillDisappear(animated)
            restore()
        }

        func disable() {
            guard let pop = navigationController?.interactivePopGestureRecognizer else { return }
            if recognizer !== pop {
                wasEnabled = pop.isEnabled
                recognizer = pop
            }
            pop.isEnabled = false
        }

        private func restore() {
            recognizer?.isEnabled = wasEnabled
            recognizer = nil
        }
    }
}
