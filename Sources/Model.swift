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

/// A confirmation that has arrived. Unassigned ones are the coloured cards on
/// home and along the top of Bookings. `ghost` is the outlined variant, whose
/// meaning isn't defined in the design yet (spec F10).
struct Booking: Identifiable {
    enum Kind { case flight, hotel, activity }
    /// Shared with the itinerary segment that stands for the same booking.
    var id = UUID()
    let kind: Kind
    let title: String
    let meta: [String]
    var ghost = false
    /// nil until it is assigned.
    var trip: UUID? = nil
    var code: String? = nil
    var detail: String? = nil
    var address = "Ebisu, Tokyo"
    var confirmed = true
    var traveler = "Traveler 1"
    /// Sort keys for the mock data, as month and day.
    var booked = 0
    var travel = 0

    /// `c/category tag`, as the Bookings cards name it.
    var category: String {
        switch kind { case .flight: "Transport"; case .hotel: "Stay"; case .activity: "Activity" }
    }
    /// The filter and detail-sheet wording.
    var type: String {
        switch kind { case .flight: "Travel"; case .hotel: "Stays"; case .activity: "Activities" }
    }
    var segmentKind: Segment.Kind {
        switch kind { case .flight: .flight; case .hotel: .stay; case .activity: .activity }
    }
    var icon: String { segmentKind.icon }
    var fill: Color? {
        ghost ? nil : (kind == .hotel ? Palette.hotelCard : Palette.flightCard)
    }
    var segment: Segment {
        Segment(id: id, kind: segmentKind, title: title, code: code, subtitle: detail,
                confirmed: confirmed, titleInk: Palette.rowTitle)
    }
}

enum BookingSort: String, CaseIterable {
    case newest = "Newest"
    case booked = "Date booked"
    case travel = "Date of travel"
}

/// The trip-card sentence is one weight throughout; only the colour changes per
/// run (spec F2). Stored as runs rather than a template because the phrasing
/// differs between cards.
struct Trip: Identifiable {
    let id = UUID()
    var name: String
    let dates: String
    let lead: String
    let tail: String
    let days: String
    let soonness: Soonness
    let place: String
    let span: String
    /// Over. It leaves home and reads greyed, like an archived one.
    var isPast = false
}

/// A card on the trip's Notifications sheet (948:47638).
struct Notice: Identifiable {
    enum Tone { case warning, info, urgent
        var ink: Color {
            switch self {
            case .warning: Palette.changed
            case .info: Palette.info
            case .urgent: Palette.destructive
            }
        }
        var icon: String { self == .warning ? "exclamationmark.triangle" : "checkmark.circle" }
    }
    let id: Int
    let tone: Tone
    let text: String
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
    var id = UUID()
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
        Trip(name: "Mexico City", dates: "3-21 Aug 2024",
             lead: "Your", tail: "trip was", days: "last year",
             soonness: .later, place: "Mexico City", span: "Aug 3-21", isPast: true),
        Trip(name: "Lisbon", dates: "2-9 Mar 2024",
             lead: "Your", tail: "trip was", days: "last year",
             soonness: .later, place: "Lisbon", span: "March 2-9", isPast: true),
    ]

    static let notices = [
        Notice(id: 0, tone: .warning,
               text: "No accommodation booked for April 23 in Oaxaca area."),
        Notice(id: 1, tone: .info,
               text: "Remember to confirm your outbound flight from LAX to Oaxaca on April 21."),
        Notice(id: 2, tone: .urgent,
               text: "Remember to confirm your return flight from Oaxaca to LAX on April 23."),
    ]

    /// Newest first: the unassigned three, then what is already on a trip.
    static let bookings: [Booking] = unassigned + itinerary + elsewhere

    private static let unassigned = [
        Booking(kind: .flight, title: "LAX -OAX",
                meta: ["Round trip", "Sep 3-Oct 12"], booked: 612, travel: 903),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Sep 3-Oct 12"], booked: 520, travel: 905),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Sep 3-Oct 12"], ghost: true, confirmed: false,
                traveler: "Traveler 2", booked: 701, travel: 910),
    ]

    /// The itinerary rows that came from a confirmation, under the same ids.
    private static var itinerary: [Booking] {
        func booking(_ day: Int, _ row: Int, _ kind: Booking.Kind, _ meta: [String],
                     booked: Int, traveler: String = "Traveler 1") -> Booking {
            let s = days[day].segments[row]
            return Booking(id: s.id, kind: kind, title: s.title, meta: meta,
                           trip: trips[0].id, code: s.code, detail: s.subtitle,
                           address: "Puerto Escondido", confirmed: s.confirmed,
                           traveler: traveler, booked: booked, travel: 421 + day)
        }
        return [
            booking(0, 0, .flight, ["American Airlines", "April 21"], booked: 302),
            booking(0, 1, .hotel, ["April 21-23"], booked: 215),
            booking(1, 0, .activity, ["April 22"], booked: 410, traveler: "Traveler 2"),
            booking(2, 1, .flight, ["American Airlines", "April 23"], booked: 303),
        ]
    }

    private static var elsewhere: [Booking] {
        [
            Booking(kind: .flight, title: "LAX-CGK", meta: ["Japan Airlines", "Sep 3"],
                    trip: trips[1].id, code: "JL61", detail: "Departure at 11:40",
                    booked: 118, travel: 903),
            Booking(kind: .hotel, title: "Hoshinoya Tokyo", meta: ["Oct 2-6"],
                    trip: trips[1].id, detail: "Check in at 15:00",
                    traveler: "Traveler 2", booked: 126, travel: 1002),
        ]
    }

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
