import UIKit

/// 운동 기록 스탬프(`metrics.*`, 1.3) 줄 구성.
///
/// 캔버스 · 칩 · 9:16 카드 · 영상 오버레이 · 월간/주간 영상 모두 `StampRenderer.block` → 여기를 거친다 (다른 경로에 따로 그리지 않는다).
/// 글자는 고정 영문 대문자(`MetricsStampFormat`), 색은 스탬프 색(`selection.ink`), 그림자는 다른 글자 스탬프와 같다.
/// 값이 없을 때: `StampContext.metricsHint` 가 `.none` 이면 아무것도 그리지 않고(줄 0개 → 조각 없음),
/// `.sample`(편집기 칩)은 같은 양식을 흐린 `--` 로, `.guide`(편집기 캔버스)는 아주 흐린 안내 문구 한 줄만 그린다.
extension StampRenderer {
    static func metricsLines(style: MetricsStampStyle, context: StampContext, color: UIColor, scale: CGFloat) -> [Line] {
        if let values = MetricsStampFormat.values(context) {
            return metricsLines(style: style, values: values, color: color, scale: scale)
        }
        switch context.metricsHint {
        case .none:
            return []
        case .sample:
            return metricsLines(style: style, values: MetricsStampFormat.placeholder, color: color.withAlphaComponent(0.45), scale: scale)
        case .guide:
            return [textLine(
                L10n.s("Apple 건강에서 운동을 불러오면 표시돼요"),
                font: UIFont.systemFont(ofSize: 30 * scale, weight: .regular),
                kern: 0.5 * scale,
                color: color.withAlphaComponent(0.5),
                gapAfter: 0
            )]
        }
    }

    private static func metricsLines(style: MetricsStampStyle, values: MetricsStampFormat.Values, color: UIColor, scale: CGFloat) -> [Line] {
        let numbers = values.numbers
        let nameFont = UIFont.systemFont(ofSize: 34 * scale, weight: .heavy)
        let numberFont = UIFont.monospacedDigitSystemFont(ofSize: 34 * scale, weight: .semibold)
        let smallFont = UIFont.monospacedDigitSystemFont(ofSize: 28 * scale, weight: .medium)

        switch style {
        case .line:
            // TENNIS   1H 45M · 668 KCAL · 137 BPM
            let text = NSMutableAttributedString()
            if let name = values.name {
                text.append(NSAttributedString(string: name, attributes: [.font: nameFont, .foregroundColor: color, .kern: 4 * scale]))
                if !numbers.isEmpty { text.append(NSAttributedString(string: "   ", attributes: [.font: numberFont])) }
            }
            if !numbers.isEmpty {
                text.append(NSAttributedString(string: numbers.joined(separator: " · "), attributes: [
                    .font: numberFont, .foregroundColor: color, .kern: 2 * scale,
                ]))
            }
            return [attributedLine(text, gapAfter: 0)]

        case .stack:
            // 작은 종목 / 큰 첫 값(보통 시간) / 나머지 값
            guard let first = numbers.first else {
                return [textLine(values.name ?? "", font: UIFont.systemFont(ofSize: 56 * scale, weight: .heavy), kern: 4 * scale, color: color, gapAfter: 0)]
            }
            var lines: [Line] = []
            if let name = values.name {
                lines.append(textLine(name, font: UIFont.systemFont(ofSize: 26 * scale, weight: .bold), kern: 5 * scale, color: color.withAlphaComponent(0.9), gapAfter: 6 * scale))
            }
            let rest = numbers.dropFirst()
            lines.append(textLine(first, font: UIFont.monospacedDigitSystemFont(ofSize: 86 * scale, weight: .heavy), kern: -1 * scale, color: color, gapAfter: rest.isEmpty ? 0 : 8 * scale))
            if !rest.isEmpty {
                lines.append(textLine(rest.joined(separator: " · "), font: smallFont, kern: 3 * scale, color: color.withAlphaComponent(0.9), gapAfter: 0))
            }
            return lines

        case .kcal:
            // 668 KCAL (큰 숫자 + 작은 단위) / TENNIS · 1H 45M · 137 BPM
            guard let hero = values.hero else {
                return [textLine(values.name ?? "", font: UIFont.systemFont(ofSize: 56 * scale, weight: .heavy), kern: 4 * scale, color: color, gapAfter: 0)]
            }
            let big = NSMutableAttributedString(string: hero.number, attributes: [
                .font: UIFont.monospacedDigitSystemFont(ofSize: 124 * scale, weight: .black), .foregroundColor: color, .kern: -2 * scale,
            ])
            big.append(NSAttributedString(string: " " + hero.unit, attributes: [
                .font: UIFont.systemFont(ofSize: 36 * scale, weight: .heavy), .foregroundColor: color, .kern: 3 * scale,
            ]))
            let heroText = "\(hero.number) \(hero.unit)"
            let others = ([values.name].compactMap { $0 } + numbers.filter { $0 != heroText && !(hero.unit == "MIN" && $0 == values.duration) })
            var lines = [attributedLine(big, gapAfter: others.isEmpty ? 0 : 4 * scale)]
            if !others.isEmpty {
                lines.append(textLine(others.joined(separator: " · "), font: smallFont, kern: 3 * scale, color: color.withAlphaComponent(0.9), gapAfter: 0))
            }
            return lines

        case .sport:
            // TENNIS (큰 종목) / ─── / 1H 45M · 668 KCAL · 137 BPM
            var lines = [textLine(
                values.name ?? "WORKOUT",
                font: UIFont.systemFont(ofSize: 50 * scale, weight: .heavy),
                kern: 5 * scale,
                color: color,
                gapAfter: numbers.isEmpty ? 0 : 12 * scale
            )]
            if !numbers.isEmpty {
                lines.append(ruleLine(width: 44 * scale, thickness: 3 * scale, color: color.withAlphaComponent(0.85), gapAfter: 12 * scale))
                lines.append(textLine(numbers.joined(separator: " · "), font: UIFont.monospacedDigitSystemFont(ofSize: 30 * scale, weight: .medium), kern: 2 * scale, color: color.withAlphaComponent(0.92), gapAfter: 0))
            }
            return lines
        }
    }

    private static func attributedLine(_ text: NSAttributedString, gapAfter: CGFloat) -> Line {
        let size = text.size()
        return Line(size: CGSize(width: ceil(size.width), height: ceil(size.height)), gapAfter: gapAfter) { rect in
            text.draw(at: rect.origin)
        }
    }
}
