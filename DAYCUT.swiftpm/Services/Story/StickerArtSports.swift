import UIKit

/// 운동 종목 스티커: 종목 색 동그란 배지 + 그림 + 아래 이름표 (TENNIS, RUN …).
/// 그림은 배지(가운데 46, 44 · 반지름 40) 안에 그린다.
extension StickerArt {
    static func source(for category: WorkoutCategory) -> StickerSource {
        .vector(aspect: 0.92, draw: { pen in
            sportBadge(pen, category: category)
        })
    }

    private static let center = (x: CGFloat(46), y: CGFloat(44))
    private static let radius: CGFloat = 40

    private static func sportBadge(_ pen: StickerPen, category: WorkoutCategory) {
        let (top, bottom) = badgeColors(category)
        let badge = pen.circle(center.x, center.y, radius)
        pen.gradient(badge, top, bottom)
        pen.clipped(to: badge) {
            illustration(pen, category: category)
        }
        pen.stroke(pen.circle(center.x, center.y, radius - 3.5), StickerInk.white.withAlphaComponent(0.45), 1.6)

        // 이름표
        let label = pen.round(8, 74, 76, 22, 11)
        pen.fill(label, StickerInk.plate)
        pen.stroke(label, top, 1.6)
        pen.text(category.englishTitle, 46, 85, size: 13.5, style: .condensed, color: StickerInk.white, kern: 1.6, maxWidth: 66)
    }

    private static func badgeColors(_ category: WorkoutCategory) -> (UIColor, UIColor) {
        switch category {
        case .tennis: return (StickerInk.rgb(0.16, 0.56, 0.36), StickerInk.rgb(0.07, 0.36, 0.24))
        case .running: return (StickerInk.rgb(1.0, 0.55, 0.25), StickerInk.rgb(0.95, 0.3, 0.2))
        case .gym: return (StickerInk.rgb(0.48, 0.3, 0.92), StickerInk.rgb(0.28, 0.14, 0.66))
        case .pilates: return (StickerInk.rgb(1.0, 0.84, 0.88), StickerInk.rgb(0.98, 0.68, 0.78))
        case .yoga: return (StickerInk.rgb(0.72, 0.62, 1.0), StickerInk.rgb(0.5, 0.4, 0.9))
        case .swimming: return (StickerInk.rgb(0.25, 0.65, 1.0), StickerInk.rgb(0.08, 0.38, 0.9))
        case .hiking: return (StickerInk.rgb(0.62, 0.84, 1.0), StickerInk.rgb(0.98, 0.86, 0.66))
        case .cycling: return (StickerInk.rgb(0.1, 0.66, 0.66), StickerInk.rgb(0.05, 0.42, 0.48))
        case .soccer: return (StickerInk.rgb(0.28, 0.74, 0.34), StickerInk.rgb(0.12, 0.5, 0.22))
        case .badminton: return (StickerInk.rgb(0.42, 0.86, 0.9), StickerInk.rgb(0.2, 0.62, 0.8))
        case .tableTennis: return (StickerInk.rgb(0.2, 0.42, 0.85), StickerInk.rgb(0.1, 0.24, 0.6))
        case .boxing: return (StickerInk.rgb(1.0, 0.82, 0.2), StickerInk.rgb(1.0, 0.6, 0.12))
        case .other: return (StickerInk.rgb(0.5, 0.5, 0.55), StickerInk.rgb(0.3, 0.3, 0.35))
        }
    }

    private static func illustration(_ pen: StickerPen, category: WorkoutCategory) {
        switch category {
        case .tennis: tennis(pen)
        case .running: running(pen)
        case .gym: gym(pen)
        case .pilates: pilates(pen)
        case .yoga: yoga(pen)
        case .swimming: swimming(pen)
        case .hiking: hiking(pen)
        case .cycling: cycling(pen)
        case .soccer: soccer(pen)
        case .badminton: badminton(pen)
        case .tableTennis: tableTennis(pen)
        case .boxing: boxing(pen)
        case .other: break
        }
    }

    // MARK: 종목 그림

    /// 테니스: 라켓 + 네온 라임 공
    private static func tennis(_ pen: StickerPen) {
        pen.rotated(-35, around: 38, 42) {
            pen.fill(pen.round(35, 50, 6, 26, 3), StickerInk.plate)
            pen.fill(pen.poly([(33, 48), (43, 48), (40, 56), (36, 56)]), StickerInk.white)
            let head = pen.oval(38, 30, 26, 34)
            pen.fill(head, StickerInk.white.withAlphaComponent(0.18))
            pen.clipped(to: head) {
                for i in 0..<6 {
                    let x = 27 + CGFloat(i) * 4.4
                    pen.stroke(pen.poly([(x, 10), (x, 50)], closed: false), StickerInk.white.withAlphaComponent(0.8), 0.9)
                    let y = 16 + CGFloat(i) * 5.4
                    pen.stroke(pen.poly([(20, y), (56, y)], closed: false), StickerInk.white.withAlphaComponent(0.8), 0.9)
                }
            }
            pen.stroke(head, StickerInk.white, 3.6)
        }
        pen.glow(StickerInk.lime, radius: 4) {
            pen.fill(pen.circle(64, 54, 12), StickerInk.lime)
        }
        let seam = UIBezierPath(arcCenter: pen.p(52, 54), radius: pen.u(9), startAngle: -.pi / 3, endAngle: .pi / 3, clockwise: true)
        pen.stroke(seam, StickerInk.white, 2)
        let seam2 = UIBezierPath(arcCenter: pen.p(76, 54), radius: pen.u(9), startAngle: .pi * 2 / 3, endAngle: .pi * 4 / 3, clockwise: true)
        pen.stroke(seam2, StickerInk.white, 2)
    }

    /// 러닝: 스피드 라인 + 러닝화
    private static func running(_ pen: StickerPen) {
        for (y, length) in [(CGFloat(36), CGFloat(14)), (46, 18), (56, 12)] {
            pen.stroke(pen.poly([(22 - length / 2, y), (22 + length / 2, y)], closed: false), StickerInk.white, 3.2)
        }
        let upper = pen.poly([(30, 58), (31, 38), (40, 34), (48, 42), (60, 45), (72, 49), (77, 56), (77, 60), (30, 60)])
        pen.fill(upper, StickerInk.white)
        pen.stroke(upper, StickerInk.plate, 2)
        pen.fill(pen.round(28, 58, 51, 8, 4), StickerInk.plate)
        pen.fill(pen.round(30, 59, 47, 3, 1.5), StickerInk.lime)
        // 스우시 · 끈
        let swoosh = UIBezierPath()
        swoosh.move(to: pen.p(36, 54))
        swoosh.addQuadCurve(to: pen.p(70, 50), controlPoint: pen.p(52, 58))
        pen.stroke(swoosh, StickerInk.orange, 3)
        for x in [CGFloat(42), 47, 52] {
            pen.stroke(pen.poly([(x, 40 + (x - 42) * 0.3), (x + 4, 43 + (x - 42) * 0.3)], closed: false), StickerInk.plate, 1.6)
        }
    }

    /// 헬스: 바벨 + 불꽃
    private static func gym(_ pen: StickerPen) {
        let flameOuter = flame(pen, cx: 46, top: 8, w: 20, h: 28)
        pen.glow(StickerInk.orange, radius: 4) {
            pen.fill(flameOuter, StickerInk.orange)
        }
        pen.fill(flame(pen, cx: 46, top: 18, w: 11, h: 18), StickerInk.yellow)
        pen.fill(pen.round(12, 47, 68, 5, 2.5), StickerInk.silver)
        for x in [CGFloat(20), 65] {
            pen.fill(pen.round(x, 34, 8, 31, 2.5), StickerInk.iron)
            pen.stroke(pen.round(x, 34, 8, 31, 2.5), StickerInk.silver, 1.2)
        }
        for x in [CGFloat(29), 58] {
            pen.fill(pen.round(x, 38, 5, 23, 2), StickerInk.iron)
            pen.stroke(pen.round(x, 38, 5, 23, 2), StickerInk.silver, 1.2)
        }
    }

    private static func flame(_ pen: StickerPen, cx: CGFloat, top: CGFloat, w: CGFloat, h: CGFloat) -> UIBezierPath {
        let path = UIBezierPath()
        let half = w / 2
        path.move(to: pen.p(cx, top))
        path.addCurve(to: pen.p(cx + half, top + h * 0.7), controlPoint1: pen.p(cx + half * 0.4, top + h * 0.3), controlPoint2: pen.p(cx + half, top + h * 0.45))
        path.addCurve(to: pen.p(cx, top + h), controlPoint1: pen.p(cx + half, top + h * 0.9), controlPoint2: pen.p(cx + half * 0.5, top + h))
        path.addCurve(to: pen.p(cx - half, top + h * 0.7), controlPoint1: pen.p(cx - half * 0.5, top + h), controlPoint2: pen.p(cx - half, top + h * 0.9))
        path.addCurve(to: pen.p(cx, top), controlPoint1: pen.p(cx - half, top + h * 0.45), controlPoint2: pen.p(cx - half * 0.2, top + h * 0.35))
        path.close()
        return path
    }

    /// 필라테스: 파스텔 매트 + 링
    private static func pilates(_ pen: StickerPen) {
        pen.rotated(-8, around: 46, 60) {
            let mat = pen.round(14, 54, 58, 12, 3)
            pen.fill(mat, StickerInk.rgb(0.72, 0.64, 1.0))
            pen.fill(pen.circle(74, 60, 8), StickerInk.rgb(0.6, 0.52, 0.95))
            pen.stroke(pen.circle(74, 60, 4), StickerInk.white.withAlphaComponent(0.6), 1.2)
        }
        pen.stroke(pen.circle(46, 30, 16), StickerInk.rgb(0.3, 0.78, 0.68), 5.5)
        for x in [CGFloat(27), 59] {
            pen.fill(pen.round(x, 25, 6, 10, 3), StickerInk.white)
        }
    }

    /// 요가: 연꽃
    private static func yoga(_ pen: StickerPen) {
        pen.fill(pen.circle(46, 22, 7), StickerInk.rgb(1.0, 0.92, 0.6))
        let petals: [(CGFloat, UIColor)] = [
            (-68, StickerInk.rgb(0.98, 0.58, 0.76)), (68, StickerInk.rgb(0.98, 0.58, 0.76)),
            (-34, StickerInk.rgb(1.0, 0.72, 0.84)), (34, StickerInk.rgb(1.0, 0.72, 0.84)),
            (0, StickerInk.rgb(1.0, 0.88, 0.93)),
        ]
        for (angle, color) in petals {
            pen.rotated(angle, around: 46, 62) {
                let petal = UIBezierPath()
                petal.move(to: pen.p(46, 62))
                petal.addCurve(to: pen.p(46, 32), controlPoint1: pen.p(36, 54), controlPoint2: pen.p(38, 40))
                petal.addCurve(to: pen.p(46, 62), controlPoint1: pen.p(54, 40), controlPoint2: pen.p(56, 54))
                petal.close()
                pen.fill(petal, color)
                pen.stroke(petal, StickerInk.white.withAlphaComponent(0.7), 1)
            }
        }
        pen.stroke(pen.wave(x0: 14, x1: 78, y: 68, amplitude: 1.8, length: 12), StickerInk.white.withAlphaComponent(0.8), 2)
    }

    /// 수영: 블루 웨이브 + 물안경
    private static func swimming(_ pen: StickerPen) {
        pen.stroke(pen.poly([(6, 34), (86, 34)], closed: false), StickerInk.plate, 3)
        for x in [CGFloat(33), 59] {
            let lens = pen.oval(x, 34, 20, 14)
            pen.fill(lens, StickerInk.cyan)
            pen.fill(pen.oval(x - 4, 31, 6, 4), StickerInk.white.withAlphaComponent(0.8))
            pen.stroke(lens, StickerInk.plate, 3)
        }
        pen.stroke(pen.poly([(43, 34), (49, 34)], closed: false), StickerInk.plate, 3)
        pen.stroke(pen.wave(x0: 4, x1: 88, y: 56, amplitude: 3.5, length: 18), StickerInk.white, 4)
        pen.stroke(pen.wave(x0: 4, x1: 88, y: 66, amplitude: 3.5, length: 18, phase: 1.6), StickerInk.white.withAlphaComponent(0.6), 3)
    }

    /// 등산: 산봉우리 + 깃발
    private static func hiking(_ pen: StickerPen) {
        pen.fill(pen.poly([(4, 84), (28, 40), (52, 84)]), StickerInk.rgb(0.42, 0.5, 0.66))
        let front = pen.poly([(22, 84), (54, 24), (88, 84)])
        pen.gradient(front, StickerInk.rgb(0.2, 0.58, 0.38), StickerInk.rgb(0.1, 0.36, 0.26))
        pen.fill(pen.poly([(54, 24), (62, 39), (57, 36), (53, 41), (49, 36), (46, 39)]), StickerInk.white)
        pen.stroke(pen.poly([(54, 24), (54, 8)], closed: false), StickerInk.plate, 2)
        pen.fill(pen.poly([(54, 8), (68, 12), (54, 17)]), StickerInk.hotRed)
    }

    /// 사이클: 바퀴 · 프레임 · 기어
    private static func cycling(_ pen: StickerPen) {
        for (x, y) in [(CGFloat(27), CGFloat(52)), (65, 52)] {
            pen.stroke(pen.circle(x, y, 13), StickerInk.white, 3.2)
            for i in 0..<6 {
                let angle = CGFloat(i) * .pi / 3
                pen.stroke(pen.poly([(x, y), (x + cos(angle) * 12, y + sin(angle) * 12)], closed: false), StickerInk.white.withAlphaComponent(0.55), 0.9)
            }
        }
        let frame = pen.poly([(27, 52), (44, 52), (38, 32), (27, 52)])
        pen.stroke(frame, StickerInk.lime, 3)
        pen.stroke(pen.poly([(38, 32), (58, 32), (44, 52)], closed: false), StickerInk.lime, 3)
        pen.stroke(pen.poly([(58, 32), (65, 52)], closed: false), StickerInk.lime, 3)
        pen.stroke(pen.poly([(57, 32), (59, 25), (66, 25)], closed: false), StickerInk.plate, 2.6)
        pen.stroke(pen.poly([(33, 29), (42, 29)], closed: false), StickerInk.plate, 3)
        // 기어
        pen.fill(pen.burst(44, 52, outer: 6.5, inner: 4.8, points: 8), StickerInk.silver)
        pen.fill(pen.circle(44, 52, 2), StickerInk.plate)
    }

    /// 축구: 축구공 + 스피드 라인
    private static func soccer(_ pen: StickerPen) {
        for (y, length) in [(CGFloat(34), CGFloat(12)), (44, 16), (54, 10)] {
            pen.stroke(pen.poly([(18 - length / 2, y), (18 + length / 2, y)], closed: false), StickerInk.white, 3)
        }
        let ball = pen.circle(54, 44, 23)
        pen.fill(ball, StickerInk.white)
        pen.clipped(to: ball) {
            pen.fill(pentagon(pen, 54, 44, 8), StickerInk.plate)
            for i in 0..<5 {
                let angle = -CGFloat.pi / 2 + CGFloat(i) * 2 * .pi / 5
                let inner = (54 + cos(angle) * 8, 44 + sin(angle) * 8)
                let outer = (54 + cos(angle) * 19, 44 + sin(angle) * 19)
                pen.stroke(pen.poly([inner, outer], closed: false), StickerInk.plate, 1.6)
                pen.fill(pentagon(pen, 54 + cos(angle) * 25, 44 + sin(angle) * 25, 8, rotation: angle + .pi / 2), StickerInk.plate)
            }
        }
        pen.stroke(ball, StickerInk.plate, 2)
    }

    private static func pentagon(_ pen: StickerPen, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, rotation: CGFloat = 0) -> UIBezierPath {
        pen.poly((0..<5).map { i in
            let angle = rotation - .pi / 2 + CGFloat(i) * 2 * .pi / 5
            return (cx + cos(angle) * r, cy + sin(angle) * r)
        })
    }

    /// 배드민턴: 라켓 + 셔틀콕
    private static func badminton(_ pen: StickerPen) {
        pen.rotated(30, around: 34, 40) {
            pen.stroke(pen.poly([(34, 50), (34, 76)], closed: false), StickerInk.plate, 3)
            pen.fill(pen.round(31.5, 66, 5, 12, 2.5), StickerInk.hotRed)
            let head = pen.oval(34, 30, 22, 28)
            pen.clipped(to: head) {
                for i in 0..<6 {
                    let x = 25 + CGFloat(i) * 3.6
                    pen.stroke(pen.poly([(x, 10), (x, 50)], closed: false), StickerInk.white.withAlphaComponent(0.75), 0.8)
                    let y = 19 + CGFloat(i) * 4.4
                    pen.stroke(pen.poly([(18, y), (50, y)], closed: false), StickerInk.white.withAlphaComponent(0.75), 0.8)
                }
            }
            pen.stroke(head, StickerInk.white, 3)
        }
        pen.rotated(-35, around: 64, 52) {
            let feathers = pen.poly([(58, 52), (70, 52), (76, 30), (52, 30)])
            pen.fill(feathers, StickerInk.white)
            pen.stroke(feathers, StickerInk.plate, 1.4)
            for x in [CGFloat(60), 64, 68] {
                pen.stroke(pen.poly([(x, 52), (x + (x - 64) * 0.6, 31)], closed: false), StickerInk.plate.withAlphaComponent(0.5), 1)
            }
            pen.fill(pen.round(57, 50, 14, 4, 2), StickerInk.hotRed)
            let cork = UIBezierPath(arcCenter: pen.p(64, 54), radius: pen.u(7), startAngle: 0, endAngle: .pi, clockwise: true)
            cork.close()
            pen.fill(cork, StickerInk.cream)
            pen.stroke(cork, StickerInk.plate, 1.4)
        }
    }

    /// 탁구: 탁구채 + 오렌지 볼
    private static func tableTennis(_ pen: StickerPen) {
        pen.rotated(35, around: 38, 44) {
            pen.fill(pen.round(34, 52, 8, 22, 3), StickerInk.rgb(0.86, 0.62, 0.36))
            pen.stroke(pen.round(34, 52, 8, 22, 3), StickerInk.rgb(0.55, 0.35, 0.18), 1.2)
            let blade = pen.circle(38, 36, 19)
            pen.fill(blade, StickerInk.rgb(0.88, 0.14, 0.2))
            pen.stroke(blade, StickerInk.plate, 2.4)
            pen.fill(pen.oval(32, 30, 10, 6), StickerInk.white.withAlphaComponent(0.25))
        }
        pen.glow(StickerInk.orange, radius: 4) {
            pen.fill(pen.circle(68, 26, 8.5), StickerInk.orange)
        }
        pen.fill(pen.circle(65.5, 23.5, 2.6), StickerInk.white.withAlphaComponent(0.8))
        for (dx, dy) in [(CGFloat(-14), CGFloat(6)), (-10, 13)] {
            pen.stroke(pen.poly([(68 + dx - 5, 26 + dy), (68 + dx, 26 + dy - 3)], closed: false), StickerInk.white, 2)
        }
    }

    /// 복싱: 글러브 + 임팩트
    private static func boxing(_ pen: StickerPen) {
        pen.fill(pen.burst(64, 26, outer: 20, inner: 11, points: 10, rotation: 0.2), StickerInk.white)
        pen.fill(pen.burst(64, 26, outer: 12, inner: 7, points: 10, rotation: 0.2), StickerInk.hotRed)
        let glove = pen.round(26, 22, 38, 36, 17)
        pen.gradient(glove, StickerInk.rgb(1.0, 0.3, 0.3), StickerInk.rgb(0.8, 0.08, 0.16))
        pen.stroke(glove, StickerInk.outline, 2.2)
        let thumb = pen.oval(26, 42, 13, 20)
        pen.fill(thumb, StickerInk.rgb(0.9, 0.16, 0.22))
        pen.stroke(thumb, StickerInk.outline, 2)
        pen.fill(pen.oval(38, 30, 14, 7), StickerInk.white.withAlphaComponent(0.35))
        let cuff = pen.round(29, 56, 32, 14, 3)
        pen.fill(cuff, StickerInk.white)
        pen.stroke(cuff, StickerInk.outline, 2)
        for x in [CGFloat(38), 45, 52] {
            pen.stroke(pen.poly([(x, 59), (x, 67)], closed: false), StickerInk.hotRed, 1.6)
        }
    }
}
