import AtlasDesign
import SwiftUI

struct PermissionWarning: View {
    let message: String
    @Environment(\.openURL) private var openURL

    var body: some View {
        ADBanner("\(message)", tone: .warning, action: ADButtonAction("Open Settings") {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        })
    }
}
