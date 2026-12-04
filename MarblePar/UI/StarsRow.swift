import SwiftUI

/// Three stars. The earned ones drop into place one after the other.
struct StarsRow: View {
    /// Nil while the level is still being played: the row is then empty.
    let stars: Int?

    @State private var landed = 0

    var body: some View {
        HStack(spacing: 14) {
            if let stars {
                ForEach(1...3, id: \.self) { index in
                    star(earned: index <= stars, hasLanded: index <= landed)
                }
            }
        }
        .task(id: stars) {
            landed = 0
            guard let stars, stars > 0 else { return }
            for index in 1...stars {
                try? await Task.sleep(nanoseconds: 260_000_000)
                if Task.isCancelled { return }
                withAnimation(.spring(response: 0.32, dampingFraction: 0.5)) {
                    landed = index
                }
            }
        }
    }

    private func star(earned: Bool, hasLanded: Bool) -> some View {
        ZStack {
            Image(systemName: "star.fill")
                .foregroundStyle(Palette.ink.color.opacity(0.14))
            if earned {
                Image(systemName: "star.fill")
                    .foregroundStyle(Palette.star.color)
                    .shadow(color: Palette.ink.color.opacity(0.25), radius: 2, y: 2)
                    .scaleEffect(hasLanded ? 1 : 1.8)
                    .offset(y: hasLanded ? 0 : -46)
                    .opacity(hasLanded ? 1 : 0)
            }
        }
        .font(.system(size: 40, weight: .bold, design: .rounded))
    }
}
