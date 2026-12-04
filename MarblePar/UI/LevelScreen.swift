import SpriteKit
import SwiftUI

/// The level screen: the tray in the middle, swipes and par at the top,
/// the buttons at the bottom.
struct LevelScreen: View {
    @StateObject private var game = GameViewModel()

    var body: some View {
        VStack(spacing: 0) {
            header
            SpriteView(scene: game.scene, preferredFramesPerSecond: 60)
                .overlay {
                    if let direction = game.demoSwipe {
                        SwipeDemo(direction: direction)
                    }
                }
            StarsRow(stars: game.stars)
                .frame(height: 56)
                .padding(.bottom, 12)
            controls
        }
        .foregroundStyle(Palette.ink.color)
        .background(Palette.background.color.ignoresSafeArea())
    }

    private var header: some View {
        VStack(spacing: 4) {
            Text(game.levelNumber, format: .number)
                .font(.system(size: 20, weight: .semibold, design: .rounded))
                .opacity(0.6)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(game.swipes, format: .number)
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                Text(verbatim: "/")
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .opacity(0.5)
                Text(game.par, format: .number)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .opacity(0.5)
            }
        }
        .padding(.top, 12)
    }

    private var controls: some View {
        HStack(spacing: 28) {
            iconButton("arrow.uturn.backward", label: "Undo", action: game.undo)
                .disabled(!game.canUndo)
                .opacity(game.canUndo ? 1 : 0.35)
            iconButton("arrow.counterclockwise", label: "Restart", action: game.restart)
            iconButton("arrow.right", label: "Next level", action: game.nextLevel)
                .disabled(!showsNext)
                .opacity(showsNext ? 1 : 0)
        }
        .padding(.bottom, 20)
    }

    private var showsNext: Bool {
        game.status == .won && game.hasNextLevel
    }

    private func iconButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .frame(width: 64, height: 64)
                .background(Palette.tray.color, in: Circle())
        }
        .accessibilityLabel(Text(label))
    }
}

#Preview {
    LevelScreen()
}
