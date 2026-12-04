import AVFoundation

/// Plays the sound effects from `Resources/Sounds`. A missing file is simply
/// silent, so the sounds can be swapped without touching the code.
final class SoundPlayer {
    static let shared = SoundPlayer()

    /// The raw value is the file name without `.wav`.
    enum Effect: String, CaseIterable {
        /// Glass on wood, when a marble stops.
        case tick
        /// Glass on glass, when marbles touch.
        case clink
        /// A marble drops into its cup.
        case plop
        /// A marble is lost in a hole or the wrong cup.
        case fall
        /// The level is won.
        case win
    }

    var isEnabled = true

    private static let voicesPerEffect = 3
    private var voices: [Effect: [AVAudioPlayer]] = [:]
    private var nextVoice: [Effect: Int] = [:]
    private var rolling: AVAudioPlayer?
    private var isRolling = false

    private init() {
        // Ambient: obeys the silent switch and does not stop the player's music.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient)
        try? session.setActive(true)

        for effect in Effect.allCases {
            guard let url = Bundle.main.url(forResource: effect.rawValue, withExtension: "wav") else { continue }
            var players: [AVAudioPlayer] = []
            for _ in 0..<Self.voicesPerEffect {
                if let player = try? AVAudioPlayer(contentsOf: url) {
                    player.prepareToPlay()
                    players.append(player)
                }
            }
            voices[effect] = players
        }

        if let url = Bundle.main.url(forResource: "roll", withExtension: "wav"),
           let player = try? AVAudioPlayer(contentsOf: url) {
            player.numberOfLoops = -1
            player.volume = 0
            player.prepareToPlay()
            rolling = player
        }
    }

    func play(_ effect: Effect, volume: Float = 1) {
        guard isEnabled, let players = voices[effect], !players.isEmpty else { return }
        let index = nextVoice[effect, default: 0] % players.count
        nextVoice[effect] = index + 1
        let player = players[index]
        player.currentTime = 0
        player.volume = max(0, min(volume, 1))
        player.play()
    }

    /// The sound of marbles rolling on wood, for as long as they roll.
    func startRolling() {
        guard isEnabled, let rolling else { return }
        isRolling = true
        rolling.volume = 0
        rolling.play()
        rolling.setVolume(0.7, fadeDuration: 0.06)
    }

    func stopRolling() {
        guard isRolling, let rolling else { return }
        isRolling = false
        rolling.setVolume(0, fadeDuration: 0.08)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, !self.isRolling else { return }
            rolling.pause()
        }
    }
}
