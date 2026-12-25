import SwiftUI
import UIKit

/// 편집 캔버스에 고정으로 얹는 DAYCUT 워터마크 (무료 버전, `FeatureFlags.exportWatermark`).
///
/// 내보내기(9:16 사진 · 영상 · 월간 결산)와 같은 `StampRenderer.drawWatermark` 로 캔버스 크기에 맞춰 그려서
/// 미리보기에서 보이는 자리 · 크기 그대로 저장된다. 끌기 · 삭제 대상이 아니므로 손가락 입력은 통과시킨다.
struct WatermarkPreviewLayer: View {
    var body: some View {
        Canvas { context, size in
            context.withCGContext { cg in
                UIGraphicsPushContext(cg)
                StampRenderer.drawWatermark(canvasSize: size)
                UIGraphicsPopContext()
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement()
        .accessibilityLabel(L10n.s("DAYCUT 워터마크"))
        .accessibilityIdentifier("stamp.watermark")
    }
}
