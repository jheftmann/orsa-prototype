import SwiftUI
import UIKit

/// Screen metrics read from the key window, then cached.
///
/// Two reasons not to use GeometryReader for this at the root: `.ignoresSafeArea()`
/// on a GeometryReader zeroes its reported `safeAreaInsets`, and a GeometryReader's
/// content closure can keep rendering stale captured state even after `body` has
/// re-run with a new value.
///
/// Cached because `body` re-runs on every scroll event, and walking
/// `connectedScenes` each time costs real frames. Fine here — portrait only, so
/// these never change after launch.
enum Screen {
    private struct Metrics {
        let top: CGFloat
        let bottom: CGFloat
        let size: CGSize
    }

    private static var cached: Metrics?

    private static var metrics: Metrics {
        if let cached { return cached }

        let window = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?
            .windows.first(where: \.isKeyWindow)
        let m = Metrics(top: max(window?.safeAreaInsets.top ?? 0, 20),
                        bottom: window?.safeAreaInsets.bottom ?? 0,
                        size: window?.bounds.size ?? UIScreen.main.bounds.size)

        // Only cache once the window is actually up, or we'd pin launch-time defaults.
        if window != nil { cached = m }
        return m
    }

    static var top: CGFloat { metrics.top }
    static var bottom: CGFloat { metrics.bottom }
    static var size: CGSize { metrics.size }
}
