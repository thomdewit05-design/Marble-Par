import SpriteKit
import SwiftUI

/// One colour, usable in SwiftUI, SpriteKit and Core Graphics.
struct PaletteColor {
    let red: Double
    let green: Double
    let blue: Double

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    init(hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    var color: Color {
        Color(red: red, green: green, blue: blue)
    }

    var skColor: SKColor {
        SKColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: 1)
    }

    func cgColor(alpha: CGFloat = 1) -> CGColor {
        SKColor(red: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: alpha).cgColor
    }

    /// Lighter for a positive amount, darker for a negative one (-1...1).
    func shaded(_ amount: Double) -> PaletteColor {
        let target: Double = amount > 0 ? 1 : 0
        let mix = min(abs(amount), 1)
        return PaletteColor(
            red: red + (target - red) * mix,
            green: green + (target - green) * mix,
            blue: blue + (target - blue) * mix
        )
    }
}

/// The colours of the game.
enum Palette {
    static let background = PaletteColor(hex: 0xF7F1E8)
    static let tray = PaletteColor(hex: 0xE2C9A0)
    static let rim = PaletteColor(hex: 0xB98F5E)
    static let ink = PaletteColor(hex: 0x3B2A20)
    static let hole = PaletteColor(hex: 0x1E1714)
    static let star = PaletteColor(hex: 0xF5B82E)

    static func marble(_ color: MarbleColor) -> PaletteColor {
        switch color {
        case .red: return PaletteColor(hex: 0xE5484D)
        case .blue: return PaletteColor(hex: 0x3E7BFA)
        case .yellow: return PaletteColor(hex: 0xF5B82E)
        case .green: return PaletteColor(hex: 0x36B37E)
        case .purple: return PaletteColor(hex: 0x8E5CF7)
        }
    }
}
