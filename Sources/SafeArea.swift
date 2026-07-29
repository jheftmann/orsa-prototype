import SwiftUI
import UIKit

/// `.ignoresSafeArea()` on a GeometryReader zeroes its reported `safeAreaInsets`,
/// so read them from the window instead. Prototype-grade, but stable.
enum SafeArea {
    private static var insets: UIEdgeInsets {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first(where: \.isKeyWindow)?.safeAreaInsets ?? .zero
    }
    static var top: CGFloat { max(insets.top, 20) }
    static var bottom: CGFloat { insets.bottom }
}
