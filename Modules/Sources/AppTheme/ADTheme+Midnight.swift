import AtlasDesign
import SwiftUI

public extension View {
    /// Applies the app's look. Every screen and widget gets it from here.
    func appTheme() -> some View {
        adTheme(.midnight)
    }

    /// Midnight's black with a thin edge, for panels and buttons that float over the map.
    func midnightSurface(in shape: some InsettableShape) -> some View {
        background(.black, in: shape)
            .overlay(shape.strokeBorder(Color.midnightBorder))
    }
}

extension ADTheme {
    /// Xcode's Midnight: black, with its purple as the only accent. Everything else keeps the
    /// system's meaning, such as gray for secondary text and red for errors. Midnight has no
    /// light version, so the app is always dark.
    static let midnight = ADTheme(
        tint: Color(red: 0.469, green: 0.426, blue: 1),
        // Easier to read on this purple than white.
        onTint: .black
    )
}

private extension Color {
    static let midnightBorder = Color(white: 0.1536)
}
