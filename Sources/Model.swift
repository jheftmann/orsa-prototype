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
    static let fabSize: CGFloat = 48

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
}

struct Trip: Identifiable {
    let id = UUID()
    let name: String
    let dates: String
}

enum Mock {
    static let trips = [Trip(name: "Trip 1", dates: "Mar 14 – Mar 22")]
}
