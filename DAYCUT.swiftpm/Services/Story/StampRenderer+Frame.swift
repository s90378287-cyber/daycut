import UIKit

/// 프레임 스탬프 그리기 (화면 전체 템플릿 3종). 편집 캔버스 · 9:16 사진/영상 카드 · 월간 영상이 모두 `drawFrame` 하나로 그린다.
///
/// 배치는 1080×1920 기준 좌표로 정하고 캔버스 가로 비율만큼 통째로 줄이거나 늘린다.
/// 글자는 인스타 스토리 위 · 아래 UI 에 가리지 않게 스탬프 모서리 여백(`Insets`) 안쪽에 둔다.
/// 글자 · 선 색 = 스탬프 색(기본 화이트). 라임 바 · REC 점 · 앰버 날짜는 고정 포인트 색.
/// 밝은 화면 · 어두운 화면 모두 읽히게 글자 · 선에 옅은 그림자(밝은 색 → 어두운 그림자)를 준다.
extension StampRenderer {
    enum FrameStyle {
        /// 스포츠 데이터 세로 바 (네온 라임 #C8FF00)
        static let lime = UIColor(red: 0xC8 / 255, green: 0xFF / 255, blue: 0x00 / 255, alpha: 1)
        /// 레트로 필름 날짜 (빈티지 앰버 #FF9F2E)
        static let amber = UIColor(red: 0xFF / 255, green: 0x9F / 255, blue: 0x2E / 255, alpha: 1)
        /// 레트로 필름 REC 점 (코랄 레드 #FF4B3E)
        static let rec = UIColor(red: 0xFF / 255, green: 0x4B / 255, blue: 0x3E / 255, alpha: 1)
        /// 프레임 안 DAYCUT 표기
        static let brand = "DAYCUT"
    }

    // MARK: - 종류 판별 · 워터마크

    static func isFrame(_ selection: StampSelection) -> Bool {
        StampFrame(presetID: selection.presetID) != nil
    }

    /// 기본 워터마크를 얹을지: 프레임 스탬프는 자체 DAYCUT 표기가 있어 기본 워터마크를 대신한다.
    static func showsDefaultWatermark(_ stamps: [StampSelection]) -> Bool {
        !stamps.contains(where: isFrame)
    }

    // MARK: - 그리기

    /// 지금 열려 있는 UIKit 그래픽 컨텍스트(캔버스 크기, 위가 y = 0)에 프레임을 화면 전체로 그린다.
    static func drawFrame(_ frame: StampFrame, ink: StampInk, context: StampContext, canvasSize: CGSize) {
        guard let cg = UIGraphicsGetCurrentContext(), canvasSize.width > 0, canvasSize.height > 0 else { return }
        let scale = canvasSize.width / referenceSize.width
        // 그림자는 변환(CTM)을 따르지 않는 기기 픽셀 단위라, 지금 픽셀 배율 × 캔버스 비율을 직접 곱한다
        let device = cg.userSpaceToDeviceSpaceTransform
        let pixels = sqrt(abs(device.a * device.d - device.b * device.c))
        let painter = FramePainter(cg: cg, ink: ink, shadowUnit: scale * (pixels > 0 ? pixels : 1))
        cg.saveGState()
        // 9:16 이 아닌 캔버스도 가운데 맞춤 (보통은 정확히 9:16)
        let offsetY = (canvasSize.height - referenceSize.height * scale) / 2
        cg.translateBy(x: 0, y: offsetY)
        cg.scaleBy(x: scale, y: scale)
        switch frame {
        case .editorial: drawEditorial(painter, context: context)
        case .sportsData: drawSportsData(painter, context: context)
        case .retroFilm: drawRetroFilm(painter, context: context)
        }
        cg.restoreGState()
    }

    /// 편집기 타일 그림: 9:16 작은 카드(어두운 사진 느낌의 바탕) 위에 프레임. height 는 포인트.
    static func frameThumbnail(_ frame: StampFrame, context: StampContext, height: CGFloat) -> UIImage {
        let size = CGSize(width: ceil(height * referenceSize.width / referenceSize.height), height: height)
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = true
        format.preferredRange = .standard
        return UIGraphicsImageRenderer(size: size, format: format).image { renderer in
            let cg = renderer.cgContext
            let colors = [UIColor(white: 0.36, alpha: 1).cgColor, UIColor(white: 0.12, alpha: 1).cgColor] as CFArray
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
                cg.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
            }
            drawFrame(frame, ink: StampInk(.white), context: context, canvasSize: size)
        }
    }

    // MARK: - 1. 에디토리얼 (매거진 타이포)

    /// 왼쪽 위: 얇은 세리프 날짜 · 굵은 `DAY N` · 헤어라인 / 왼쪽 아래: 자간 넓은 메타(종목 · 운동 시간 · 시각) / 오른쪽 아래: DAYCUT
    private static func drawEditorial(_ p: FramePainter, context: StampContext) {
        let left = Insets.side
        let bottom = referenceSize.height - Insets.bottom
        let color = p.ink.uiColor

        let date = FrameFormat.editorialDate(context.day)
        let dateFont = FrameFont.serif(46, weight: .light)
        var y = Insets.top - (dateFont.ascender - dateFont.capHeight)
        p.text(date, font: dateFont, kern: 3, color: color, at: CGPoint(x: left, y: y))
        y += dateFont.ascender + 22

        let dayFont = UIFont.systemFont(ofSize: 124, weight: .heavy)
        let dayTop = y - (dayFont.ascender - dayFont.capHeight)
        p.text("DAY \(context.countInMonth)", font: dayFont, kern: -2, color: color, at: CGPoint(x: left, y: dayTop))
        let lineY = dayTop + dayFont.ascender + 30
        p.fill(CGRect(x: left, y: lineY, width: 380, height: 2), color: color.withAlphaComponent(0.85))

        // 오른쪽 아래 DAYCUT (메타 줄과 같은 바닥선)
        let brandFont = UIFont.systemFont(ofSize: 26, weight: .semibold)
        let brand = p.attributed(FrameStyle.brand, font: brandFont, kern: 8, color: color.withAlphaComponent(0.9))
        let brandSize = brand.size()
        p.draw(brand, at: CGPoint(
            x: referenceSize.width - Insets.side - brandSize.width + 8,
            y: bottom - brandFont.ascender
        ))

        // 왼쪽 아래 메타: TENNIS · 90 MIN · 08:30 AM (없는 값은 빠지고, 다 없으면 줄도 없다)
        let parts = [
            context.category?.englishTitle,
            context.metrics.duration.map(FrameFormat.minutes),
            context.time.map(FrameFormat.time12),
        ].compactMap { $0 }
        guard !parts.isEmpty else { return }
        let maxWidth = referenceSize.width - Insets.side * 2 - brandSize.width - 48
        let meta = p.fitted(parts.joined(separator: "  ·  "), size: 28, minSize: 18, weight: .medium, kern: 7, color: color, maxWidth: maxWidth)
        p.draw(meta.text, at: CGPoint(x: left, y: bottom - meta.font.ascender))
    }

    // MARK: - 2. 스포츠 데이터 (NRC 풍)

    /// 왼쪽 위: 라임 세로 바 + 굵은 기울임 숫자 · 종목 / 아래: 옅은 그라데이션 + 데이터 행(TIME | CALORIES | BPM) / 오른쪽 아래: DAYCUT
    private static func drawSportsData(_ p: FramePainter, context: StampContext) {
        let color = p.ink.uiColor
        let bottom = referenceSize.height - Insets.bottom

        // 아래 그라데이션: 글자가 밝으면 어둡게, 글자가 어두우면 밝게 깔아 데이터 행이 늘 읽히게
        let shade: UIColor = p.ink.isLight ? .black : .white
        p.verticalGradient(
            CGRect(x: 0, y: referenceSize.height * 0.56, width: referenceSize.width, height: referenceSize.height * 0.44),
            from: shade.withAlphaComponent(0), to: shade.withAlphaComponent(p.ink.isLight ? 0.62 : 0.5)
        )

        // 왼쪽 위: 라임 바 + 숫자(이번 달 몇 번째) + 종목
        let barWidth: CGFloat = 12
        let textX = Insets.side + barWidth + 28
        let numberFont = FrameFont.italic(200, weight: .black)
        let numberTop = Insets.top - (numberFont.ascender - numberFont.capHeight)
        p.text("\(context.countInMonth)", font: numberFont, kern: -6, color: color, at: CGPoint(x: textX, y: numberTop))
        let numberBaseline = numberTop + numberFont.ascender
        let labelFont = FrameFont.italic(44, weight: .heavy)
        let labelTop = numberBaseline + 26 - (labelFont.ascender - labelFont.capHeight)
        p.text(context.category?.englishTitle ?? "WORKOUT", font: labelFont, kern: 5, color: color, at: CGPoint(x: textX + 4, y: labelTop))
        let barBottom = labelTop + labelFont.ascender
        p.fill(CGRect(x: Insets.side, y: Insets.top, width: barWidth, height: barBottom - Insets.top), color: FrameStyle.lime, shadow: false)

        // 오른쪽 아래 DAYCUT
        let brandFont = UIFont.systemFont(ofSize: 26, weight: .semibold)
        let brand = p.attributed(FrameStyle.brand, font: brandFont, kern: 8, color: color.withAlphaComponent(0.9))
        let brandSize = brand.size()
        p.draw(brand, at: CGPoint(x: referenceSize.width - Insets.side - brandSize.width + 8, y: bottom - brandFont.ascender))

        // 데이터 행: 값이 있는 칸만. 지금은 운동 데이터 입력이 없어 날짜 · 시작 시각으로 대신 채운다
        let slots = FrameFormat.dataSlots(context)
        let labelSmall = UIFont.systemFont(ofSize: 22, weight: .semibold)
        let valueFont = FrameFont.italic(60, weight: .black, monospacedDigits: true)
        let valueBaseline = bottom
        let labelBaseline = valueBaseline - valueFont.capHeight - 22
        var x = Insets.side
        for (index, slot) in slots.enumerated() {
            let label = p.attributed(slot.label, font: labelSmall, kern: 4, color: color.withAlphaComponent(0.72))
            let value = p.attributed(slot.value, font: valueFont, kern: 0, color: color)
            p.draw(label, at: CGPoint(x: x, y: labelBaseline - labelSmall.ascender))
            p.draw(value, at: CGPoint(x: x, y: valueBaseline - valueFont.ascender))
            x += max(label.size().width, value.size().width)
            if index < slots.count - 1 {
                x += 30
                let top = labelBaseline - labelSmall.capHeight
                p.fill(CGRect(x: x, y: top, width: 2, height: valueBaseline - top), color: color.withAlphaComponent(0.4))
                x += 32
            }
        }
    }

    // MARK: - 3. 레트로 필름 (캠코더 · 필름 프레임)

    /// 네 모서리 L자 뷰파인더 · 왼쪽 위 REC · 오른쪽 위 배터리 · 왼쪽 아래 `DAYCUT · 16:45` · 오른쪽 아래 앰버 날짜 `'26 12 25`
    private static func drawRetroFilm(_ p: FramePainter, context: StampContext) {
        let color = p.ink.uiColor
        let box = CGRect(x: 60, y: 150, width: referenceSize.width - 120, height: referenceSize.height - 150 - 230)
        let pad: CGFloat = 44

        // 뷰파인더 모서리
        let arm: CGFloat = 78
        let line: CGFloat = 5
        let corners: [(CGPoint, CGFloat, CGFloat)] = [
            (CGPoint(x: box.minX, y: box.minY), 1, 1), (CGPoint(x: box.maxX, y: box.minY), -1, 1),
            (CGPoint(x: box.minX, y: box.maxY), 1, -1), (CGPoint(x: box.maxX, y: box.maxY), -1, -1),
        ]
        let path = UIBezierPath()
        for (corner, dx, dy) in corners {
            path.move(to: CGPoint(x: corner.x + arm * dx, y: corner.y))
            path.addLine(to: corner)
            path.addLine(to: CGPoint(x: corner.x, y: corner.y + arm * dy))
        }
        p.stroke(path, color: color.withAlphaComponent(0.95), width: line)

        // 왼쪽 위 REC
        let monoFont = UIFont.monospacedSystemFont(ofSize: 34, weight: .semibold)
        let rec = p.attributed("REC", font: monoFont, kern: 5, color: color)
        let recTop = box.minY + pad
        let dotRadius: CGFloat = 12
        let lineMid = recTop + monoFont.ascender - monoFont.capHeight / 2
        p.fillEllipse(CGRect(x: box.minX + pad, y: lineMid - dotRadius, width: dotRadius * 2, height: dotRadius * 2), color: FrameStyle.rec)
        p.draw(rec, at: CGPoint(x: box.minX + pad + dotRadius * 2 + 16, y: recTop))

        // 오른쪽 위 배터리 (3/4)
        let body = CGRect(x: box.maxX - pad - 8 - 72, y: lineMid - 17, width: 72, height: 34)
        p.stroke(UIBezierPath(roundedRect: body, cornerRadius: 6), color: color, width: 4)
        p.fill(CGRect(x: body.maxX + 3, y: body.midY - 7, width: 6, height: 14), color: color)
        for index in 0..<3 {
            p.fill(CGRect(x: body.minX + 8 + CGFloat(index) * 18, y: body.minY + 8, width: 13, height: body.height - 16), color: color)
        }

        // 왼쪽 아래 DAYCUT · 16:45 (시각을 모르면 DAYCUT 만)
        let smallMono = UIFont.monospacedSystemFont(ofSize: 30, weight: .medium)
        let stamp = [FrameStyle.brand, context.time.map(FrameFormat.time24)].compactMap { $0 }.joined(separator: " · ")
        let baseline = box.maxY - pad
        p.text(stamp, font: smallMono, kern: 3, color: color, at: CGPoint(x: box.minX + pad, y: baseline - smallMono.ascender))

        // 오른쪽 아래 앰버 디지털 날짜: 밝은 화면에서도 보이게 어두운 그림자 → 그 위에 앰버 빛 번짐
        let dateFont = UIFont.monospacedDigitSystemFont(ofSize: 58, weight: .bold)
        let date = p.attributed(FrameFormat.filmDate(context.day), font: dateFont, kern: 6, color: FrameStyle.amber)
        let dateOrigin = CGPoint(x: box.maxX - pad - date.size().width + 6, y: baseline - dateFont.ascender)
        p.draw(date, at: dateOrigin)
        p.draw(date, at: dateOrigin, glow: FrameStyle.amber)
    }
}

// MARK: - 도우미

/// 프레임 그리기 도우미: 1080 기준 좌표로 글자 · 선 · 면을 그리고, 색에 맞는 그림자를 준다
private struct FramePainter {
    let cg: CGContext
    let ink: StampInk
    /// 그림자 1 단위 (1080 기준 1pt 의 기기 픽셀)
    let shadowUnit: CGFloat

    private func applyShadow() {
        // 밝은 화면 위 흰 글자도 읽히게 좁고 진한 그림자 (작은 메타 글자 테두리)
        if ink.isLight {
            cg.setShadow(offset: CGSize(width: 0, height: 2 * shadowUnit), blur: 10 * shadowUnit, color: UIColor.black.withAlphaComponent(0.6).cgColor)
        } else {
            cg.setShadow(offset: .zero, blur: 10 * shadowUnit, color: UIColor.white.withAlphaComponent(0.5).cgColor)
        }
    }

    func attributed(_ string: String, font: UIFont, kern: CGFloat, color: UIColor) -> NSAttributedString {
        NSAttributedString(string: string, attributes: [.font: font, .kern: kern, .foregroundColor: color])
    }

    func draw(_ text: NSAttributedString, at point: CGPoint, glow: UIColor? = nil) {
        cg.saveGState()
        if let glow {
            cg.setShadow(offset: .zero, blur: 14 * shadowUnit, color: glow.withAlphaComponent(0.85).cgColor)
        } else {
            applyShadow()
        }
        text.draw(at: point)
        cg.restoreGState()
    }

    func text(_ string: String, font: UIFont, kern: CGFloat, color: UIColor, at point: CGPoint) {
        draw(attributed(string, font: font, kern: kern, color: color), at: point)
    }

    /// 너비에 맞을 때까지 글자 크기를 줄인 한 줄
    func fitted(
        _ string: String, size: CGFloat, minSize: CGFloat, weight: UIFont.Weight, kern: CGFloat, color: UIColor, maxWidth: CGFloat
    ) -> (text: NSAttributedString, font: UIFont) {
        var size = size
        while true {
            let font = UIFont.systemFont(ofSize: size, weight: weight)
            let text = attributed(string, font: font, kern: kern * size / 28, color: color)
            if text.size().width <= maxWidth || size <= minSize { return (text, font) }
            size -= 1
        }
    }

    func fill(_ rect: CGRect, color: UIColor, shadow: Bool = true) {
        cg.saveGState()
        if shadow { applyShadow() }
        cg.setFillColor(color.cgColor)
        cg.fill(rect)
        cg.restoreGState()
    }

    func fillEllipse(_ rect: CGRect, color: UIColor) {
        cg.saveGState()
        applyShadow()
        cg.setFillColor(color.cgColor)
        cg.fillEllipse(in: rect)
        cg.restoreGState()
    }

    func stroke(_ path: UIBezierPath, color: UIColor, width: CGFloat) {
        cg.saveGState()
        applyShadow()
        cg.setStrokeColor(color.cgColor)
        cg.setLineWidth(width)
        cg.setLineCap(.square)
        cg.setLineJoin(.miter)
        cg.addPath(path.cgPath)
        cg.strokePath()
        cg.restoreGState()
    }

    func verticalGradient(_ rect: CGRect, from top: UIColor, to bottom: UIColor) {
        let colors = [top.cgColor, bottom.cgColor] as CFArray
        guard let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) else { return }
        cg.saveGState()
        cg.clip(to: rect)
        cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: rect.minY), end: CGPoint(x: 0, y: rect.maxY), options: [.drawsAfterEndLocation])
        cg.restoreGState()
    }
}

/// 프레임 글꼴 (시스템 글꼴만)
enum FrameFont {
    /// 세리프 (New York)
    static func serif(_ size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.serif) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }

    /// 기울임 산세리프 (숫자 고정폭 선택). 기울임만 붙이면 굵기가 보통으로 돌아가서 굵기를 다시 넣는다.
    static func italic(_ size: CGFloat, weight: UIFont.Weight, monospacedDigits: Bool = false) -> UIFont {
        let base = monospacedDigits
            ? UIFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
            : UIFont.systemFont(ofSize: size, weight: weight)
        let symbolic = base.fontDescriptor.symbolicTraits.union(.traitItalic)
        let descriptor = base.fontDescriptor.addingAttributes([
            .traits: [
                UIFontDescriptor.TraitKey.weight: weight.rawValue,
                UIFontDescriptor.TraitKey.symbolic: symbolic.rawValue,
            ] as [UIFontDescriptor.TraitKey: Any],
        ])
        let font = UIFont(descriptor: descriptor, size: size)
        // 기울임이 안 붙었으면(글꼴이 무시한 경우) 예전 방식으로 기울임만이라도
        if font.fontDescriptor.symbolicTraits.contains(.traitItalic) { return font }
        guard let fallback = base.fontDescriptor.withSymbolicTraits(symbolic) else { return base }
        return UIFont(descriptor: fallback, size: size)
    }

    /// 글꼴 굵기 (점검용)
    static func weight(of font: UIFont) -> CGFloat {
        let traits = font.fontDescriptor.object(forKey: .traits) as? [UIFontDescriptor.TraitKey: Any]
        return (traits?[.weight] as? NSNumber).map { CGFloat(truncating: $0) } ?? 0
    }
}

/// 프레임 글자 형식. 그림 속 글자라 화면 언어와 상관없이 영어 · 숫자 고정 형식이다.
enum FrameFormat {
    private static let posix = Locale(identifier: "en_US_POSIX")

    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = posix
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = Calendar.daycut.timeZone
        formatter.dateFormat = format
        return formatter
    }

    private static let editorialFormatter = formatter("MMM d, yyyy")
    private static let time12Formatter = formatter("hh:mm a")
    private static let time24Formatter = formatter("HH:mm")
    private static let shortDateFormatter = formatter("MMM d")

    /// `DEC 25, 2026`
    static func editorialDate(_ day: CutDay) -> String {
        editorialFormatter.string(from: day.date()).uppercased()
    }

    /// `DEC 25`
    static func shortDate(_ day: CutDay) -> String {
        shortDateFormatter.string(from: day.date()).uppercased()
    }

    /// `'26 12 25`
    static func filmDate(_ day: CutDay) -> String {
        String(format: "'%02d %02d %02d", day.year % 100, day.month, day.day)
    }

    /// `08:30 AM`
    static func time12(_ date: Date) -> String { time12Formatter.string(from: date) }

    /// `16:45`
    static func time24(_ date: Date) -> String { time24Formatter.string(from: date) }

    /// `90 MIN`
    static func minutes(_ seconds: TimeInterval) -> String {
        "\(max(1, Int((seconds / 60).rounded()))) MIN"
    }

    /// `45:12` · `1:30:00`
    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, secs) : String(format: "%02d:%02d", minutes, secs)
    }

    struct Slot: Hashable {
        var label: String
        var value: String
    }

    /// 스포츠 데이터 행: TIME | CALORIES | BPM 중 값이 있는 칸만 (추후 HealthKit).
    /// 셋 다 없으면(지금 앱) 날짜 · 시작 시각 칸으로 채운다.
    static func dataSlots(_ context: StampContext) -> [Slot] {
        let metrics = context.metrics
        let slots = [
            metrics.duration.map { Slot(label: "TIME", value: clock($0)) },
            metrics.activeCalories.map { Slot(label: "CALORIES", value: "\($0)") },
            metrics.averageHeartRate.map { Slot(label: "BPM", value: "\($0)") },
        ].compactMap { $0 }
        if !slots.isEmpty { return slots }
        return [
            Slot(label: "DATE", value: shortDate(context.day)),
            context.time.map { Slot(label: "START", value: time24($0)) },
        ].compactMap { $0 }
    }
}
