import AtlasDesign
import SwiftUI

/// An icon whose whole 44-point square responds to touch, not just the glyph.
struct PanelIcon: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        ADIcon(systemName: systemImage, color: \.tint, accessibilityLabel: title)
            .frame(width: 44, height: 44)
            .contentShape(.rect)
    }
}
