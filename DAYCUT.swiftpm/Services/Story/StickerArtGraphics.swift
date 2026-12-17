import UIKit

/// 감성 그래픽 스티커 (8비트 픽셀 · 네온 · 포인트 배지). 모두 벡터로 그린다.
extension StickerArt {
    static func source(for sticker: GraphicSticker) -> StickerSource {
        switch sticker {
        case .battery: return .vector(aspect: 1.62, draw: battery)
        case .pixelHeart: return .vector(aspect: 1.1, draw: pixelHeart)
        case .pixelFlame: return .vector(aspect: 0.78, draw: pixelFlame)
        case .sparkles: return .vector(aspect: 1.0, draw: sparkles)
        case .sparkleHeart: return .vector(aspect: 1.1, draw: sparkleHeart)
        case .complete: return .vector(aspect: 2.0, draw: complete)
        case .soundOn: return .vector(aspect: 2.2, draw: soundOn)
        case .sweatBolt: return .vector(aspect: 1.0, draw: sweatBolt)
        case .heartRate: return .vector(aspect: 2.0, draw: heartRate)
        case .energyWave: return .vector(aspect: 2.0, draw: energyWave)
        }
    }

    // MARK: 8비트 픽셀 · 네온

    /// 방전 배터리 1% — 검은 판 위 라임 픽셀 테두리, 빨간 칸 하나
    private static func battery(_ pen: StickerPen) {
        pen.fill(pen.round(3, 14, 156, 72, 14), StickerInk.plate)
        pen.glow(StickerInk.lime, radius: 4) {
            // 모서리를 비운 네 막대 = 픽셀 테두리
            pen.fill(pen.poly([(18, 22), (136, 22), (136, 28), (18, 28)]), StickerInk.lime)
            pen.fill(pen.poly([(18, 72), (136, 72), (136, 78), (18, 78)]), StickerInk.lime)
            pen.fill(pen.poly([(12, 28), (18, 28), (18, 72), (12, 72)]), StickerInk.lime)
            pen.fill(pen.poly([(136, 28), (142, 28), (142, 72), (136, 72)]), StickerInk.lime)
            // 배터리 꼭지
            pen.fill(pen.poly([(142, 40), (150, 40), (150, 60), (142, 60)]), StickerInk.lime)
        }
        pen.glow(StickerInk.hotRed, radius: 4) {
            pen.fill(pen.poly([(24, 34), (34, 34), (34, 66), (24, 66)]), StickerInk.hotRed)
        }
        pen.glow(StickerInk.lime, radius: 3) {
            pen.text("1%", 86, 50, size: 34, style: .mono, color: StickerInk.lime, kern: 2)
        }
    }

    /// 8비트 픽셀 하트
    private static func pixelHeart(_ pen: StickerPen) {
        let rows = [
            ".KKK...KKK.",
            "KRRRK.KRRRK",
            "KRWWRKRRRRK",
            "KRWRRRRRRDK",
            "KRRRRRRRRDK",
            ".KRRRRRRDK.",
            "..KRRRRDK..",
            "...KRRDK...",
            "....KDK....",
            ".....K.....",
        ]
        pen.pixels(rows, palette: [
            "K": StickerInk.outline,
            "R": StickerInk.hotRed,
            "D": StickerInk.rgb(0.78, 0.08, 0.25),
            "W": StickerInk.rgb(1.0, 0.86, 0.9),
        ], in: CGRect(x: 2, y: 2, width: pen.width - 4, height: 96))
    }

    /// 8비트 픽셀 불꽃
    private static func pixelFlame(_ pen: StickerPen) {
        let rows = [
            "....K....",
            "...KOK...",
            "...KOOK..",
            "..KOOOK..",
            ".KOOYOOK.",
            ".KOYYOOK.",
            "KOOYYYOOK",
            "KOYYWYYOK",
            "KOYWWWYOK",
            "KOYWWWYOK",
            ".KOYYYOK.",
            "..KKKKK..",
        ]
        pen.pixels(rows, palette: [
            "K": StickerInk.outline,
            "O": StickerInk.orange,
            "Y": StickerInk.yellow,
            "W": StickerInk.cream,
        ], in: CGRect(x: 1, y: 1, width: pen.width - 2, height: 98))
    }

    /// 글리터 · 스파클 별
    private static func sparkles(_ pen: StickerPen) {
        let big = pen.sparkle(42, 56, 40)
        pen.glow(StickerInk.gold, radius: 5) {
            pen.gradient(big, StickerInk.rgb(1.0, 0.96, 0.6), StickerInk.rgb(1.0, 0.62, 0.18))
        }
        pen.fill(pen.sparkle(42, 56, 14, pinch: 0.2), StickerInk.white.withAlphaComponent(0.9))
        pen.glow(StickerInk.lime, radius: 4) {
            pen.fill(pen.sparkle(80, 22, 17), StickerInk.lime)
        }
        pen.glow(StickerInk.neonPink, radius: 4) {
            pen.fill(pen.sparkle(82, 80, 11), StickerInk.neonPink)
        }
        // 글리터 점
        let dots: [(CGFloat, CGFloat, CGFloat, UIColor)] = [
            (12, 16, 3.2, StickerInk.white), (66, 44, 2.4, StickerInk.white), (92, 50, 2.6, StickerInk.cyan),
            (16, 92, 2.4, StickerInk.gold), (60, 94, 3, StickerInk.white), (28, 8, 2, StickerInk.neonPink),
        ]
        for (x, y, r, color) in dots {
            pen.fill(pen.circle(x, y, r), color)
        }
    }

    /// 반짝이 테두리 하트
    private static func sparkleHeart(_ pen: StickerPen) {
        let heart = pen.heart(8, 10, 94, 84)
        pen.glow(StickerInk.neonPink, radius: 6) {
            pen.gradient(heart, StickerInk.rgb(1.0, 0.5, 0.78), StickerInk.rgb(0.95, 0.12, 0.45))
        }
        // 반짝이 테두리: 흰 점선
        pen.stroke(pen.heart(14, 16, 82, 72), StickerInk.white, 3.6, dash: [0.1, 7])
        // 윤기
        pen.fill(pen.oval(32, 30, 16, 10), StickerInk.white.withAlphaComponent(0.55))
        pen.glow(StickerInk.white, radius: 3) {
            pen.fill(pen.sparkle(94, 12, 11), StickerInk.white)
            pen.fill(pen.sparkle(10, 78, 8), StickerInk.gold)
        }
    }

    // MARK: 포인트 배지 · 그래픽 태그

    /// 100% 완료 게이지 배지
    private static func complete(_ pen: StickerPen) {
        pen.fill(pen.round(3, 14, 194, 72, 36), StickerInk.plate)
        pen.stroke(pen.round(3, 14, 194, 72, 36), StickerInk.lime, 2.5)
        pen.glow(StickerInk.lime, radius: 3) {
            pen.text("100%", 56, 51, size: 36, style: .italic, color: StickerInk.lime, maxWidth: 80)
        }
        pen.text("COMPLETE", 142, 33, size: 11, style: .heavy, color: StickerInk.white.withAlphaComponent(0.85), kern: 2.4)
        // 게이지: 다섯 칸 모두 찬 상태
        pen.stroke(pen.round(102, 42, 82, 22, 6), StickerInk.lime, 2)
        pen.glow(StickerInk.lime, radius: 3) {
            for i in 0..<5 {
                pen.fill(pen.round(106 + CGFloat(i) * 15.4, 46, 12.4, 14, 2), StickerInk.lime)
            }
        }
    }

    /// SOUND ON 배지 — 스피커 + 소리 물결
    private static func soundOn(_ pen: StickerPen) {
        let plate = pen.round(3, 18, 214, 64, 32)
        pen.fill(plate, StickerInk.plate)
        pen.glow(StickerInk.neonPink, radius: 5) {
            pen.stroke(plate, StickerInk.neonPink, 3)
        }
        // 스피커
        pen.fill(pen.poly([(24, 42), (33, 42), (46, 31), (46, 69), (33, 58), (24, 58)]), StickerInk.white)
        let near = UIBezierPath(arcCenter: pen.p(48, 50), radius: pen.u(9), startAngle: -.pi / 4, endAngle: .pi / 4, clockwise: true)
        let far = UIBezierPath(arcCenter: pen.p(48, 50), radius: pen.u(17), startAngle: -.pi / 4, endAngle: .pi / 4, clockwise: true)
        pen.stroke(near, StickerInk.neonPink, 3.4)
        pen.stroke(far, StickerInk.neonPink, 3.4)
        pen.text("SOUND ON", 140, 50, size: 27, style: .condensed, color: StickerInk.white, kern: 2, maxWidth: 128)
    }

    /// 땀방울 + 번개 배지
    private static func sweatBolt(_ pen: StickerPen) {
        let badge = pen.circle(50, 50, 47)
        pen.gradient(badge, StickerInk.rgb(0.25, 0.55, 1.0), StickerInk.rgb(0.12, 0.22, 0.85))
        pen.stroke(pen.circle(50, 50, 41), StickerInk.white.withAlphaComponent(0.35), 1.6, dash: [2, 3])
        let bolt = pen.poly([(50, 10), (24, 54), (43, 54), (34, 90), (68, 42), (49, 42), (60, 10)])
        pen.glow(StickerInk.yellow, radius: 5) {
            pen.fill(bolt, StickerInk.yellow)
        }
        pen.stroke(bolt, StickerInk.outline, 2.4)
        let drop = pen.drop(76, top: 18, r: 9)
        pen.fill(drop, StickerInk.cyan)
        pen.stroke(drop, StickerInk.outline, 2)
        pen.fill(pen.oval(73, 36, 3, 6), StickerInk.white.withAlphaComponent(0.8))
        pen.fill(pen.drop(18, top: 60, r: 5), StickerInk.cyan)
    }

    /// 심박수 BPM — 심전도 선 + 하트
    private static func heartRate(_ pen: StickerPen) {
        let plate = pen.round(3, 14, 194, 72, 22)
        pen.fill(plate, StickerInk.plate)
        pen.stroke(plate, StickerInk.hotRed.withAlphaComponent(0.8), 2.2)
        let ecg = pen.poly([(14, 52), (40, 52), (48, 40), (56, 62), (66, 22), (77, 76), (86, 48), (94, 52), (122, 52)], closed: false)
        pen.glow(StickerInk.hotRed, radius: 5) {
            pen.stroke(ecg, StickerInk.hotRed, 4.6)
        }
        pen.stroke(ecg, StickerInk.white.withAlphaComponent(0.7), 1.4)
        pen.glow(StickerInk.hotRed, radius: 4) {
            pen.fill(pen.heart(140, 24, 28, 25), StickerInk.hotRed)
        }
        pen.text("BPM", 154, 66, size: 22, style: .condensed, color: StickerInk.white, kern: 3)
    }

    /// 에너지 웨이브 — 세 가닥 네온 물결
    private static func energyWave(_ pen: StickerPen) {
        let plate = pen.round(3, 18, 194, 64, 32)
        pen.fill(plate, StickerInk.plate)
        pen.clipped(to: plate) {
            let waves: [(UIColor, CGFloat, CGFloat)] = [
                (StickerInk.cyan, 0, 12), (StickerInk.neonPink, 2.1, 10), (StickerInk.lime, 4.2, 14),
            ]
            for (color, phase, amplitude) in waves {
                pen.glow(color, radius: 4) {
                    pen.stroke(pen.wave(x0: 10, x1: 190, y: 50, amplitude: amplitude, length: 60, phase: phase), color, 3.6)
                }
            }
        }
        pen.stroke(plate, StickerInk.white.withAlphaComponent(0.25), 1.4)
    }
}
