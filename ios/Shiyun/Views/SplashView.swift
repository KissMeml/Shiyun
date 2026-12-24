import SwiftUI

/// iOS 冷启动开屏动画：与 Android 对齐，把品牌图标按 2×2 分成 4 块，
/// 从四角旋转缩放滑入拼合，停留后淡出到主界面。
struct ShiyunSplashView: View {
    let onFinished: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    @State private var assembled = false
    @State private var showFull = false
    @State private var finished = false

    private let iconSize: CGFloat = 150
    private let delays: [Double] = [0.0, 0.22, 0.16, 0.42]
    private let rotations: [Double] = [-28, 28, 24, -24]

    var body: some View {
        ZStack {
            (colorScheme == .dark ? Color(red: 0.07, green: 0.07, blue: 0.07) : Color(red: 0.98, green: 0.98, blue: 0.98))
                .ignoresSafeArea()
            ZStack(alignment: .topLeading) {
                ForEach(0..<4, id: \.self) { index in
                    let row = index / 2
                    let col = index % 2
                    let half = iconSize / 2
                    let gridX = CGFloat(col) * half
                    let gridY = CGFloat(row) * half
                    let enterX = (col == 0 ? -1 : 1) * CGFloat(62)
                    let enterY = (row == 0 ? -1 : 1) * CGFloat(62)
                    piece(index)
                        .frame(width: half, height: half)
                        .clipped()
                        .offset(
                            x: assembled ? gridX : gridX + enterX,
                            y: assembled ? gridY : gridY + enterY
                        )
                        .rotationEffect(.degrees(assembled ? 0 : rotations[index]))
                        .scaleEffect(assembled ? 1 : 0.58)
                        .opacity(showFull ? 0 : 1)
                        .animation(
                            .timingCurve(0.35, 0.0, 0.20, 1.0, duration: 1.0)
                                .delay(delays[index]),
                            value: assembled
                        )
                }
                Image("app_icon_splash")
                    .resizable()
                    .interpolation(.high)
                    .frame(width: iconSize, height: iconSize)
                    .opacity(showFull ? 1 : 0)
                    .animation(.easeOut(duration: 0.18), value: showFull)
            }
            .frame(width: iconSize, height: iconSize, alignment: .topLeading)
        }
        .accessibilityHidden(true)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                assembled = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.42) {
                showFull = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                guard !finished else { return }
                finished = true
                onFinished()
            }
        }
    }

    @ViewBuilder
    private func piece(_ index: Int) -> some View {
        let row = index / 2
        let col = index % 2
        ZStack(alignment: .topLeading) {
            Image("app_icon_splash")
                .resizable()
                .interpolation(.high)
                .frame(width: iconSize, height: iconSize)
                .offset(x: -CGFloat(col) * iconSize / 2, y: -CGFloat(row) * iconSize / 2)
        }
        .frame(width: iconSize / 2, height: iconSize / 2, alignment: .topLeading)
    }
}
