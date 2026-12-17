import SwiftUI

/// 영상 하이라이트 구간 고르기: 길이(1 · 2 · 3초) + 시작 위치 슬라이더 + 타임라인 표시
struct VideoTrimControls: View {
    let duration: Double
    @Binding var start: Double
    @Binding var length: Double

    var body: some View {
        let options = TrimMath.lengthOptions(forDuration: duration)
        let maxStart = max(0, duration - length)

        VStack(alignment: .leading, spacing: DCSpacing.m) {
            if options.isEmpty {
                Text("영상이 1초보다 짧아서 전체를 써요.")
                    .font(DCFont.caption)
                    .foregroundStyle(DCColor.textSecondary)
            } else {
                Picker("구간 길이", selection: $length) {
                    ForEach(options, id: \.self) { option in
                        Text("\(Int(option))초").tag(option)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityIdentifier("addCut.trimLength")
            }

            TrimRangeBar(duration: duration, start: start, length: length)
                .frame(height: 10)

            if maxStart >= 0.1 {
                Slider(value: $start, in: 0...maxStart)
                    .tint(DCColor.accentForeground)
                    .accessibilityLabel("구간 시작 위치")
                    .accessibilityIdentifier("addCut.trimStart")
            }

            HStack {
                Text(maxStart >= 0.1
                     ? String(format: "%.1f초 ~ %.1f초", start, start + length)
                     : "영상 전체를 써요")
                Spacer()
                Text(String(format: "전체 %.1f초", duration))
            }
            .font(DCFont.caption.monospacedDigit())
            .foregroundStyle(DCColor.textSecondary)
            .accessibilityIdentifier("addCut.trimRange")
        }
    }
}

/// 전체 영상 길이 위에 고른 구간을 라임색으로 표시
private struct TrimRangeBar: View {
    let duration: Double
    let start: Double
    let length: Double

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let safeDuration = max(duration, 0.001)
            let x = width * CGFloat(start / safeDuration)
            let w = max(4, width * CGFloat(min(length, duration) / safeDuration))
            ZStack(alignment: .leading) {
                Capsule().fill(DCColor.surfaceRaised)
                Capsule()
                    .fill(DCColor.accent)
                    .frame(width: min(w, width))
                    .offset(x: min(x, max(0, width - w)))
            }
        }
        .accessibilityHidden(true)
    }
}
