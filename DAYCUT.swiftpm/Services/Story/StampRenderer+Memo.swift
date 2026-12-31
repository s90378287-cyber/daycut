import UIKit

/// 한 줄 메모 스탬프(`memo.*`, 1.3) 줄 구성.
///
/// 캔버스 · 칩 · 9:16 카드 · 영상 오버레이 · 월간/주간 영상 모두 `StampRenderer.block` → 여기를 거친다 (다른 경로에 따로 그리지 않는다).
/// 글자는 사용자가 쓴 메모 그대로(번역하지 않는다, 최대 `WorkoutCut.memoLimit` 자), 색은 스탬프 색(`selection.ink`),
/// 그림자는 다른 글자 스탬프와 같다. 긴 메모는 자동 줄바꿈하고, 세 줄을 넘으면 글자를 줄여 세 줄 안에 맞춘다.
/// 메모가 없을 때: `StampContext.memoHint` 가 `.none` 이면 아무것도 그리지 않고(줄 0개 → 조각 없음),
/// `.sample`(편집기 칩)은 같은 양식을 흐린 "오늘의 한 줄"로, `.guide`(편집기 캔버스)는 아주 흐린 안내 문구 한 줄만 그린다.
extension StampRenderer {
    /// 메모 줄 최대 수 (넘으면 글자를 줄인다)
    static let memoMaxLines = 3

    static func memoLines(style: MemoStampStyle, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        if let memo = WorkoutCut.cleanedMemo(context.memo) {
            return [memoLine(style: style, text: memo, color: color, scale: scale)]
        }
        switch context.memoHint {
        case .none:
            return []
        case .sample:
            return [memoLine(style: style, text: L10n.s("오늘의 한 줄"), color: color.withAlphaComponent(0.45), scale: scale)]
        case .guide:
            return [textLine(
                L10n.s("한 줄 메모를 쓰면 표시돼요"),
                font: UIFont.systemFont(ofSize: 30 * scale, weight: .regular),
                kern: 0.5 * scale,
                color: color.withAlphaComponent(0.5),
                gapAfter: 0
            )]
        }
    }

    private static func memoLine(style: MemoStampStyle, text: String, color: UIColor, scale: CGFloat) -> Line {
        switch style {
        case .plain:
            // 가운데 정렬 글자
            let body = wrappedText(text, size: 48, minSize: 28, weight: .semibold, maxWidth: 820, alignment: .center, color: color, scale: scale)
            return Line(size: body.size, gapAfter: 0) { rect in
                body.draw(rect.origin)
            }

        case .label:
            // 반투명 둥근 바탕 + 글자. 밝은 글자는 어두운 바탕, 어두운 글자는 밝은 바탕 (사진 밝기와 상관없이 읽힌다)
            let body = wrappedText(text, size: 40, minSize: 26, weight: .bold, maxWidth: 740, alignment: .center, color: color, scale: scale)
            let padH = 30 * scale
            let padV = 18 * scale
            let size = CGSize(width: ceil(body.size.width + padH * 2), height: ceil(body.size.height + padV * 2))
            let fill = memoLabelFill(for: color)
            let radius = min(size.height / 2, 34 * scale)
            return Line(size: size, gapAfter: 0) { rect in
                fill.setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
                body.draw(CGPoint(x: rect.minX + padH, y: rect.minY + padV))
            }

        case .quote:
            // 왼쪽 세로 바 + 왼쪽 정렬 글자
            let body = wrappedText(text, size: 42, minSize: 26, weight: .medium, maxWidth: 760, alignment: .natural, color: color, scale: scale)
            let barWidth = 6 * scale
            let gap = 22 * scale
            let size = CGSize(width: ceil(barWidth + gap + body.size.width), height: body.size.height)
            let barColor = color.withAlphaComponent(color.cgColor.alpha * 0.85)
            return Line(size: size, gapAfter: 0) { rect in
                barColor.setFill()
                UIBezierPath(roundedRect: CGRect(x: rect.minX, y: rect.minY + 4 * scale, width: barWidth, height: max(rect.height - 8 * scale, barWidth)),
                             cornerRadius: barWidth / 2).fill()
                body.draw(CGPoint(x: rect.minX + barWidth + gap, y: rect.minY))
            }
        }
    }

    /// 줄바꿈한 글자 덩어리: 크기 + 그리기
    struct WrappedText {
        var size: CGSize
        var lineCount: Int
        var draw: (CGPoint) -> Void
    }

    /// `maxWidth`(1080 캔버스 기준 포인트) 안에서 줄바꿈하고, `memoMaxLines` 줄을 넘으면 `minSize` 까지 글자를 줄인다.
    /// 한글은 낱말 단위로 줄을 바꾼다(`hangulWordPriority`).
    static func wrappedText(
        _ string: String, size: CGFloat, minSize: CGFloat, weight: UIFont.Weight, maxWidth: CGFloat,
        alignment: NSTextAlignment, color: UIColor, scale: CGFloat
    ) -> WrappedText {
        let width = maxWidth * scale
        var pointSize = size
        while true {
            let font = UIFont.systemFont(ofSize: pointSize * scale, weight: weight)
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = alignment
            paragraph.lineBreakMode = .byWordWrapping
            paragraph.lineBreakStrategy = .hangulWordPriority
            paragraph.lineSpacing = pointSize * 0.18 * scale
            let text = NSAttributedString(string: string, attributes: [
                .font: font, .foregroundColor: color, .kern: 0.5 * scale, .paragraphStyle: paragraph,
            ])
            let bounds = text.boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil
            )
            let lineHeight = font.lineHeight + paragraph.lineSpacing
            let lines = max(1, Int(((bounds.height + paragraph.lineSpacing) / max(lineHeight, 1)).rounded()))
            if lines <= memoMaxLines || pointSize <= minSize {
                let drawSize = CGSize(width: ceil(bounds.width), height: ceil(bounds.height))
                return WrappedText(size: drawSize, lineCount: lines) { origin in
                    text.draw(with: CGRect(origin: origin, size: drawSize), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                }
            }
            pointSize = max(minSize, pointSize - 2)
        }
    }

    /// 라벨 바탕색: 글자가 밝으면 반투명 검정, 어두우면 반투명 흰색 (글자 투명도 — 칩 자리표시 — 를 따른다)
    static func memoLabelFill(for color: UIColor) -> UIColor {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 1
        if !color.getRed(&red, green: &green, blue: &blue, alpha: &alpha) {
            var white: CGFloat = 0
            color.getWhite(&white, alpha: &alpha)
            red = white; green = white; blue = white
        }
        let luminance = 0.299 * red + 0.587 * green + 0.114 * blue
        return luminance > 0.55
            ? UIColor.black.withAlphaComponent(0.42 * alpha)
            : UIColor.white.withAlphaComponent(0.72 * alpha)
    }
}
