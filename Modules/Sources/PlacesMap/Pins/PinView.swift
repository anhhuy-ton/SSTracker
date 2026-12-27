import AtlasDesign
import SwiftUI

/// A map pin like the system's `Marker`, which can't be scaled, that grows while it's lifted.
/// Its tip is at the bottom centre, so place it with a `.bottom` anchor.
struct PinView: View {
    let color: Color
    let isLifted: Bool

    @Environment(\.adTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: -2) {
            Image(systemName: "mappin")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(color.gradient, in: .circle)
            PinTip()
                .fill(color)
                .frame(width: 10, height: 6)
        }
        .shadow(color: .black.opacity(isLifted ? 0.4 : 0.3), radius: isLifted ? 6 : 2, y: isLifted ? 4 : 1)
        // Growing from the tip keeps it on the exact spot it points at.
        .scaleEffect(isLifted ? 1.5 : 1, anchor: .bottom)
        .animation(theme.motion.animation(\.playful, reduceMotion: reduceMotion), value: isLifted)
        // Easier to grab than the pin alone, with the tip still at the bottom centre.
        .frame(width: 48, height: 48, alignment: .bottom)
        .contentShape(.rect)
    }
}

private struct PinTip: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}

#Preview {
    HStack(spacing: 40) {
        PinView(color: .accentColor, isLifted: false)
        PinView(color: .accentColor, isLifted: true)
        PinView(color: .gray, isLifted: false)
    }
    .padding(40)
}
