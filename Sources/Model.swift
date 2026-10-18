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

    /// Only notifications and itinerary are flat fills; the map is an image.
    var fill: Color {
        switch self {
        case .notifications: Palette.sheetOkay
        case .map: Palette.pageBG
        case .itinerary: Palette.pageBG
        }
    }
}

enum Layout {
    static let sliver: CGFloat = 36          // v2: sheet tops step 184 -> 220 -> 256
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

    /// One gutter for everything that sits against the screen edge.
    static let gutter: CGFloat = 16

    /// How fast top slivers slide up relative to the expanded card's scroll.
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

// MARK: - Domain

enum Soonness { case soon, later
    var color: Color { self == .soon ? Palette.soonSoon : Palette.soonLater }
}

/// A booking not yet attached to a trip. Drawn as the coloured cards in the
/// home strip. `ghost` is the outlined variant, whose meaning isn't defined in
/// the design yet (spec F10).
struct Booking: Identifiable {
    enum Kind { case flight, hotel }
    let id = UUID()
    let kind: Kind
    let title: String
    let meta: [String]
    let ghost: Bool

    var label: String { kind == .flight ? "FLIGHT" : "HOTEL" }
    var icon: String { kind == .flight ? "icon-travel" : "icon-hotel" }
    var fill: Color? { ghost ? nil : (kind == .flight ? Palette.flightCard : Palette.hotelCard) }
    var ink: Color { ghost ? Palette.textDefault : Palette.textSubtle }
    var labelInk: Color { ghost ? Palette.ghostBorder : Palette.textSubtle }
    var metaInk: Color { ghost ? Palette.ghostMeta : Palette.cardMeta }
}

/// The trip-card sentence is one weight throughout; only the colour changes per
/// run (spec F2). Stored as runs rather than a template because the phrasing
/// differs between cards.
struct Trip: Identifiable {
    let id = UUID()
    let name: String
    let dates: String
    let lead: String
    let tail: String
    let days: String
    let soonness: Soonness
    let place: String
    let span: String
}

struct Segment: Identifiable {
    enum Kind { case flight, stay, activity
        var icon: String {
            switch self {
            case .flight: "icon-travel"
            case .stay: "icon-hotel"
            case .activity: "icon-coffee"
            }
        }
        var ink: Color {
            switch self {
            case .flight: Palette.iconFlight
            case .stay: Palette.iconHotel
            case .activity: Palette.iconActivity
            }
        }
    }
    let id = UUID()
    let kind: Kind
    let title: String
    let code: String?
    let subtitle: String?
    let confirmed: Bool
    /// Spec F3: row titles are inconsistent in the design (#000 vs #282828).
    /// Kept per-row to match the pixels rather than normalised.
    let titleInk: Color

    var dot: Color { confirmed ? Palette.confirmed : Palette.planning }
}

struct Day: Identifiable {
    let id = UUID()
    let number: String
    let date: String
    let place: String
    let segments: [Segment]
}

enum Mock {
    static let trips = [
        Trip(name: "Oaxaca Trip", dates: "Aug 3-21",
             lead: "Your", tail: "is coming up in", days: "13 days",
             soonness: .soon, place: "Huatulco", span: "April 21-May 2"),
        Trip(name: "Indonesia & Japan", dates: "Sep 3-Oct 12",
             lead: "Your", tail: "trip is coming up in", days: "43 days",
             soonness: .later, place: "Huatulco", span: "April 21-May 2"),
    ]

    static let bookings = [
        Booking(kind: .flight, title: "LAX -OAX",
                meta: ["Round trip", "Sep 3-Oct 12"], ghost: false),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Sep 3-Oct 12"], ghost: false),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Sep 3-Oct 12"], ghost: true),
    ]

    // Copy verbatim from the design, including its errors (spec F8).
    static let days = [
        Day(number: "1", date: "Monday, April 21", place: "Los Angeles/Oaxaca", segments: [
            Segment(kind: .flight, title: "LAX-OAX", code: "AA2656",
                    subtitle: "Departure at 12:21", confirmed: false,
                    titleInk: Palette.textDefault),
            Segment(kind: .stay, title: "Check in: Casa Wabi", code: nil,
                    subtitle: "Check out at 11:00", confirmed: false,
                    titleInk: Palette.rowTitle),
            Segment(kind: .flight, title: "Hotel shuttle", code: nil,
                    subtitle: nil, confirmed: false, titleInk: Palette.rowTitle),
        ]),
        Day(number: "2", date: "Tuesday, April 22", place: "Oaxaca", segments: [
            Segment(kind: .activity, title: "Anthropology Museum", code: "AA2656",
                    subtitle: "3 Avenida Chapultepec", confirmed: false,
                    titleInk: Palette.rowTitle),
        ]),
        Day(number: "3", date: "Wednesday, April 23", place: "Oaxaca/Los Angeles", segments: [
            Segment(kind: .stay, title: "Check out: Casa Wabi", code: nil,
                    subtitle: "Check out at 11:00", confirmed: true,
                    titleInk: Palette.rowTitle),
            Segment(kind: .flight, title: "OAX-LAX", code: "AA2656",
                    subtitle: "Departure at 12:21", confirmed: true,
                    titleInk: Palette.rowTitle),
            Segment(kind: .flight, title: "Ride with Blanca", code: nil,
                    subtitle: nil, confirmed: false, titleInk: Palette.textDefault),
        ]),
    ]
}
