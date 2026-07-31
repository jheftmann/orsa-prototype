import SwiftUI

/// Fixed back-to-front stacking order. Never changes.
enum Panel: Int, CaseIterable, Identifiable {
    case notifications = 0
    case map = 1
    case itinerary = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .notifications: "Notifications"
        case .map: "Map"
        case .itinerary: "Itinerary"
        }
    }

    var color: Color {
        switch self {
        case .notifications: Color(red: 1.0, green: 0.62, blue: 0.62)
        case .map: Color(red: 0.69, green: 0.96, blue: 0.56)
        case .itinerary: Color(red: 0.56, green: 0.85, blue: 0.97)
        }
    }
}

enum Layout {
    static let headerBar: CGFloat = 46
    static let sliver: CGFloat = 48
    static let cardCorner: CGFloat = 16

    /// "atom / add button" in Figma — the circle that opens the create sheet and
    /// becomes its close control.
    static let addButton: CGFloat = 48

    /// Arbitrary for now; in the real app the sheet sizes to its content.
    static let sheetHeight: CGFloat = 210
    /// Inset of the add button from the sheet's top-right corner.
    static let sheetButtonInset: CGFloat = 20

    /// Sliver spacing multiplier while the create sheet is open — the stack
    /// compresses so each card peeks at about half its usual height.
    static let sheetCompression: CGFloat = 0.5

    /// One gutter for everything that sits against the screen edge — header,
    /// avatar, card content, FAB.
    static let gutter: CGFloat = 16

    /// How fast top slivers slide up relative to the expanded card's scroll.
    /// 0 = they hold position, 1 = they track the card exactly. Tunable.
    static let sliverParallax: CGFloat = 0.5

    /// How much taller than the screen a card body is, i.e. how far the
    /// expanded card can travel up over the header before its content ends.
    static let overscroll: CGFloat = 260

    /// Card expand/collapse. Quick, with a little overshoot as it lands.
    static var slide: Animation { .spring(response: 0.34, dampingFraction: 0.68) }

    /// Pushing into a trip — slightly longer, barely any bounce.
    static var present: Animation { .spring(response: 0.42, dampingFraction: 0.82) }

    /// Changing views (horizontal). Vertical motion is reserved for layers
    /// *within* a view; horizontal means you've gone somewhere else.
    static var push: Animation { .spring(response: 0.42, dampingFraction: 0.86) }
}

struct Trip: Identifiable {
    let id = UUID()
    let name: String
    let dates: String
}

enum Mock {
    static let trips = [Trip(name: "Trip 1", dates: "Mar 14 – Mar 22")]
}
