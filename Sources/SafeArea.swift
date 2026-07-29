import SwiftUI
import UIKit

/// Screen metrics read straight from the key window.
///
/// Two reasons not to use GeometryReader for this at the root: `.ignoresSafeArea()`
/// on a GeometryReader zeroes its reported `safeAreaInsets`, and a GeometryReader's
/// content closure can keep rendering stale captured state even after `body` has
/// re-run with a new value.
enum Screen {
    private static var window: UIWindow? {
        (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first(where: \.isKeyWindow)
    }

    static var top: CGFloat { max(window?.safeAreaInsets.top ?? 0, 20) }
    static var bottom: CGFloat { window?.safeAreaInsets.bottom ?? 0 }
    static var size: CGSize { window?.bounds.size ?? UIScreen.main.bounds.size }
}
