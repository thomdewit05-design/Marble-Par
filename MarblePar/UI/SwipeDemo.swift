import SwiftUI

/// A hand that shows the right swipe once, without words. Only on level 1.
struct SwipeDemo: View {
    let direction: Direction

    @State private var progress: CGFloat = 0
    @State private var visibility: Double = 0

    private static let travel: CGFloat = 150

    var body: some View {
        Image(systemName: "hand.point.up.fill")
            .font(.system(size: 54, weight: .regular, design: .rounded))
            .foregroundStyle(Palette.ink.color)
            .shadow(color: Palette.background.color, radius: 3)
            .offset(
                x: CGFloat(direction.dx) * (progress - 0.5) * Self.travel,
                y: CGFloat(direction.dy) * (progress - 0.5) * Self.travel + 70
            )
            .opacity(visibility)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .task {
                try? await Task.sleep(nanoseconds: 600_000_000)
                withAnimation(.easeIn(duration: 0.25)) {
                    visibility = 0.9
                }
                withAnimation(.easeInOut(duration: 0.9).delay(0.25)) {
                    progress = 1
                }
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                withAnimation(.easeOut(duration: 0.35)) {
                    visibility = 0
                }
            }
    }
}
