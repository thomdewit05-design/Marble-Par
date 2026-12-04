import UIKit

/// Vibration: light at every stop, a success signal on a win, an error
/// signal on a mistake.
final class Haptics {
    static let shared = Haptics()

    var isEnabled = true

    private let impact = UIImpactFeedbackGenerator(style: .light)
    private let notification = UINotificationFeedbackGenerator()

    private init() {}

    /// Wakes the hardware up, so the first tap comes without delay.
    func prepare() {
        guard isEnabled else { return }
        impact.prepare()
    }

    func stop(intensity: CGFloat) {
        guard isEnabled else { return }
        impact.impactOccurred(intensity: max(0.3, min(intensity, 1)))
    }

    func success() {
        guard isEnabled else { return }
        notification.notificationOccurred(.success)
    }

    func failure() {
        guard isEnabled else { return }
        notification.notificationOccurred(.error)
    }
}
