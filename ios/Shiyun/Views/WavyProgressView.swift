import SwiftUI
import UIKit

/// 下载中的波浪进度条（对齐 Android Material 3 Expressive 波浪效果）。
/// 使用 Canvas + TimelineView，仅下载中运行动画；暂停/静态进度保持平直，低端机也能承受。
struct ShiyunWavyProgressBar: View {
    let progress: Double
    var active: Bool = true
    var tint: Color = ShiyunPalette.blue
    var track: Color = Color(UIColor.tertiarySystemFill)
    var height: CGFloat = 9

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !active || reduceMotion)) { timeline in
            Canvas { context, size in
                let radius = size.height / 2
                let trackRect = CGRect(origin: .zero, size: size)
                context.fill(Path(roundedRect: trackRect, cornerRadius: radius), with: .color(track))

                let clamped = CGFloat(min(max(progress, 0), 1))
                guard clamped > 0.001 else { return }
                let fillWidth = size.width * clamped
                let moving = active && !reduceMotion
                let amplitude: CGFloat = moving ? min(2.4, size.height * 0.32) : 0
                let wavelength = max(18, size.height * 2.8)
                let phase = CGFloat(timeline.date.timeIntervalSinceReferenceDate * 3.4)

                var path = Path()
                path.move(to: CGPoint(x: 0, y: size.height))
                let steps = max(2, Int(fillWidth / 1.5))
                for i in 0...steps {
                    let x = fillWidth * CGFloat(i) / CGFloat(steps)
                    let y = size.height / 2 + sin((x / wavelength) * 2 * .pi - phase) * amplitude
                    path.addLine(to: CGPoint(x: x, y: y))
                }
                path.addLine(to: CGPoint(x: fillWidth, y: size.height))
                path.closeSubpath()

                context.clip(to: Path(roundedRect: trackRect, cornerRadius: radius))
                context.fill(path, with: .color(tint))
            }
        }
        .frame(height: height)
    }
}
