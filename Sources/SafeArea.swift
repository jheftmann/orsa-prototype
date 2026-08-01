import SwiftUI
import UIKit
import Observation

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

    static func invalidate() { cached = nil }
}

/// Until a key window exists, `Screen` can only report fallback insets
/// (top 20, bottom 0) — and since those aren't observable, a view that renders
/// first would keep the wrong layout indefinitely. With `bottom` wrong the add
/// button sits low enough for the home-indicator gesture to swallow its taps.
/// This forces a re-read and a re-render once the window is actually up.
@Observable
final class ScreenWatcher {
    private(set) var generation = 0

    @ObservationIgnored private var tokens: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default
        for name in [UIWindow.didBecomeKeyNotification,
                     UIApplication.didBecomeActiveNotification] {
            tokens.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Screen.invalidate()
                self?.generation += 1
            })
        }
    }

    deinit {
        tokens.forEach(NotificationCenter.default.removeObserver)
    }
}
