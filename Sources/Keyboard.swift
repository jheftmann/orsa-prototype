import SwiftUI
import UIKit
import Observation

/// Publishes the live keyboard height so the create sheet can ride on top of it.
///
/// Read from notifications rather than letting SwiftUI's safe area handle it:
/// the root ZStack uses `.ignoresSafeArea()`, which also ignores the keyboard
/// region, and explicit control is easier to reason about than fighting that.
@Observable
final class Keyboard {
    var height: CGFloat = 0
    /// The system's own animation duration, so anything tracking the keyboard
    /// can move on the same clock instead of snapping ahead of it.
    var duration: Double = 0.25

    @ObservationIgnored private var tokens: [NSObjectProtocol] = []

    init() {
        let center = NotificationCenter.default

        tokens.append(center.addObserver(
            forName: UIResponder.keyboardWillChangeFrameNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let frame = note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect
            else { return }
            if let d = note.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double,
               d > 0 {
                self?.duration = d
            }
            self?.height = max(0, Screen.size.height - frame.origin.y)
        })

        tokens.append(center.addObserver(
            forName: UIResponder.keyboardWillHideNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.height = 0
        })
    }

    deinit {
        tokens.forEach(NotificationCenter.default.removeObserver)
    }
}
