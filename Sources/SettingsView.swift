import SwiftUI

/// Empty white body, as drawn. This exists to study the horizontal
/// change-of-view transition and the back-arrow breadcrumb, not its content.
struct SettingsView: View {
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat

    var body: some View {
        Color.white
            .frame(width: width, height: screenH - headerBottom)
            .offset(y: headerBottom)
    }
}
