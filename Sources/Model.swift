import SwiftUI
import CoreLocation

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
    /// How far the itinerary is pulled down before past days return.
    static let pullForPast: CGFloat = 50
    static let cardCorner: CGFloat = 16

    /// "atom / add button" in Figma — the circle that opens the create sheet and
    /// becomes its close control.
    static let addButton: CGFloat = 48
    /// The floating add button sits this far from the right and bottom edges of
    /// the screen, home indicator included.
    static let addInset: CGFloat = 36
    /// How long the add button keeps its label on home and the first trip.
    static let greeting = Duration.seconds(3)

    /// One gutter for everything that sits against the screen edge.
    static let gutter: CGFloat = 16

    /// How fast top slivers slide up relative to the expanded card's scroll.
    static let sliverParallax: CGFloat = 0.5

    /// How much taller than the screen a card body is, i.e. how far the
    /// expanded card can travel up over the header before its content ends.
    static let overscroll: CGFloat = 260

    /// How far a sheet's surface runs on below the screen, so the overshoot
    /// never shows a gap under it.
    static let bounceRoom: CGFloat = 80

    /// How long a sheet must be still to count as open.
    static let sheetStill: Duration = .milliseconds(150)

    /// The example sentence in an empty field: a letter typed, the hold once
    /// it's whole, and the empty pause before the next.
    static let typeStep: Duration = .milliseconds(15)
    static let exampleDwell: Duration = .milliseconds(1800)
    static let exampleGap: Duration = .milliseconds(300)

    /// Every vertical slide: sheets, the trip page's cards, opening a trip.
    /// A little overshoot as it lands. Each moves its own height in the same
    /// time, so a tall sheet travels faster and they feel alike.
    static var slide: Animation { .spring(response: 0.45, dampingFraction: 0.68) }

    /// Small moves that answer a finger at once: the add button and a drag.
    static var quick: Animation { .spring(response: 0.34, dampingFraction: 0.68) }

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
    var at: CLLocationCoordinate2D? = nil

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
                confirmed: confirmed, titleInk: Palette.rowTitle, at: at)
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
    /// Every date of the trip, booked or not.
    var itinerary: [Day] = []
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
    /// Where its pin goes on the trip map.
    var at: CLLocationCoordinate2D? = nil

    var dot: Color { confirmed ? Palette.confirmed : Palette.planning }
}

struct Day: Identifiable {
    let id = UUID()
    let number: String
    let date: String
    let place: String
    let segments: [Segment]
    /// Month and day, to match a booking's date. 0 when the trip has no dates.
    var monthDay = 0
    /// Only set while the trip is under way (793:28216).
    var isPast = false
    var isToday = false
}

/// Mock data. Each trip has its own dates, itinerary and places.
enum Mock {
    static let trips = [newYork, oaxaca, japan, mexicoCity, lisbon]

    // MARK: Trips

    /// Under way, whenever the app is run: it started yesterday.
    static let newYork: Trip = {
        let start = calendar.date(byAdding: .day, value: -1,
                                  to: calendar.startOfDay(for: Date()))!
        let end = calendar.date(byAdding: .day, value: 4, to: start)!
        let sameMonth = calendar.isDate(start, equalTo: end, toGranularity: .month)
        func short(_ date: Date, _ format: String) -> String { text(date, format) }
        return Trip(
            name: "New York",
            dates: "\(short(start, "MMM d"))-\(short(end, sameMonth ? "d" : "MMM d"))",
            lead: "Your", tail: "trip is on", days: "day 2 of 5", soonness: .soon,
            place: "New York",
            span: "\(short(start, "MMMM d"))-\(short(end, sameMonth ? "d" : "MMMM d"))",
            itinerary: days(from: start, count: 5, today: 2, plan: [
                1: ("Los Angeles/New York", [
                    row(.flight, "LAX-JFK", "DL402", "Departure at 08:15", true, 40.6413, -73.7781),
                    row(.stay, "Check in: The Ludlow", nil, "Check out at 11:00", true, 40.7218, -73.9875),
                ]),
                2: ("New York", [
                    row(.activity, "Dinner at Via Carota", nil, "51 Grove Street", true, 40.7332, -74.0036),
                ]),
                3: ("New York", [
                    row(.activity, "The Met", nil, "1000 Fifth Avenue", false, 40.7794, -73.9632),
                ]),
            ]))
    }()

    static let oaxaca = Trip(
        name: "Oaxaca Trip", dates: "April 21-May 2",
        lead: "Your", tail: "is coming up in", days: "13 days", soonness: .soon,
        place: "Huatulco and Zihuatanejo", span: "April 21-May 2",
        itinerary: days(from: date(2025, 4, 21), count: 12, plan: [
            1: ("Los Angeles/Oaxaca", [
                row(.flight, "LAX-OAX", "AA2656", "Departure at 12:21", false, 16.9999, -96.7266,
                    ink: Palette.textDefault),
                row(.stay, "Check in: Casa Wabi", nil, "Check out at 11:00", false, 15.7712, -96.9820),
                row(.flight, "Hotel shuttle", nil, nil, false),
            ]),
            2: ("Oaxaca", [
                row(.activity, "Anthropology Museum", "AA2656", "3 Avenida Chapultepec", false,
                    15.8617, -97.0667),
            ]),
            12: ("Oaxaca/Los Angeles", [
                row(.stay, "Check out: Casa Wabi", nil, "Check out at 11:00", true, 15.7712, -96.9820),
                row(.flight, "OAX-LAX", "AA2656", "Departure at 12:21", true, 16.9999, -96.7266),
                row(.flight, "Ride with Blanca", nil, nil, false, ink: Palette.textDefault),
            ]),
        ]))

    static let japan = Trip(
        name: "Indonesia & Japan", dates: "Sep 3-Oct 12",
        lead: "Your", tail: "trip is coming up in", days: "43 days", soonness: .later,
        place: "Bali and Tokyo", span: "Sep 3-Oct 12",
        itinerary: days(from: date(2025, 9, 3), count: 40, plan: [
            1: ("Los Angeles/Jakarta", [
                row(.flight, "LAX-CGK", "JL61", "Departure at 11:40", true, -6.1256, 106.6559),
            ]),
            3: ("Bali", [
                row(.stay, "Check in: Alila Uluwatu", nil, "Check in at 14:00", true, -8.8452, 115.1250),
            ]),
            6: ("Bali", [
                row(.activity, "Tegallalang rice terraces", nil, "Jalan Raya Tegallalang", false,
                    -8.4312, 115.2793),
            ]),
            30: ("Tokyo", [
                row(.stay, "Hoshinoya Tokyo", nil, "Check in at 15:00", true, 35.6867, 139.7650),
            ]),
            40: ("Tokyo/Los Angeles", [
                row(.flight, "HND-LAX", "JL62", "Departure at 17:05", true, 35.5494, 139.7798),
            ]),
        ]))

    static let mexicoCity = Trip(
        name: "Mexico City", dates: "3-21 Aug 2024",
        lead: "Your", tail: "trip was", days: "last year", soonness: .later,
        place: "Mexico City", span: "August 3-21", isPast: true,
        itinerary: days(from: date(2024, 8, 3), count: 19, plan: [
            1: ("Los Angeles/Mexico City", [
                row(.flight, "LAX-MEX", "AM647", "Departure at 09:30", true, 19.4363, -99.0721),
                row(.stay, "Check in: Casa Pani", nil, "Check out at 12:00", true, 19.4270, -99.1676),
            ]),
            4: ("Mexico City", [
                row(.activity, "Casa Luis Barragán", nil, "General Francisco Ramírez 12", true,
                    19.4108, -99.1921),
            ]),
            19: ("Mexico City/Los Angeles", [
                row(.flight, "MEX-LAX", "AM646", "Departure at 18:10", true, 19.4363, -99.0721),
            ]),
        ]))

    static let lisbon = Trip(
        name: "Lisbon", dates: "2-9 Mar 2024",
        lead: "Your", tail: "trip was", days: "last year", soonness: .later,
        place: "Lisbon", span: "March 2-9", isPast: true,
        itinerary: days(from: date(2024, 3, 2), count: 8, plan: [
            1: ("Los Angeles/Lisbon", [
                row(.flight, "LAX-LIS", "TP238", "Departure at 16:50", true, 38.7742, -9.1342),
            ]),
            2: ("Lisbon", [
                row(.stay, "Check in: Memmo Alfama", nil, "Check out at 11:00", true, 38.7108, -9.1300),
                row(.activity, "Belém Tower", nil, "Avenida Brasília", true, 38.6916, -9.2160),
            ]),
        ]))

    // MARK: Notifications

    static let notices: [UUID: [Notice]] = [
        oaxaca.id: [
            Notice(id: 0, tone: .warning,
                   text: "No accommodation booked for May 2 in Oaxaca area."),
            Notice(id: 1, tone: .info,
                   text: "Remember to confirm your outbound flight from LAX to Oaxaca on April 21."),
            Notice(id: 2, tone: .urgent,
                   text: "Remember to confirm your return flight from Oaxaca to LAX on May 2."),
        ],
        newYork.id: [
            Notice(id: 0, tone: .warning,
                   text: "No return flight booked from New York."),
        ],
        japan.id: [
            Notice(id: 0, tone: .info,
                   text: "Remember to confirm your outbound flight from LAX to Jakarta on September 3."),
        ],
    ]

    // MARK: Bookings

    /// Newest first: the unassigned three, then what is already on a trip.
    static let bookings: [Booking] = unassigned + onOaxaca + onJapan

    private static let unassigned = [
        Booking(kind: .flight, title: "LAX -OAX",
                meta: ["Round trip", "Sep 3-Oct 12"], booked: 612, travel: 903),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Oct 6-10"], booked: 520, travel: 1006,
                at: CLLocationCoordinate2D(latitude: 35.6467, longitude: 139.7101)),
        Booking(kind: .hotel, title: "Tokyu Stay Shibuya Ebusu",
                meta: ["Oct 10-12"], ghost: true, confirmed: false,
                traveler: "Traveler 2", booked: 701, travel: 1010),
    ]

    /// The itinerary rows that came from a confirmation, under the same ids.
    private static func booking(_ trip: Trip, _ day: Int, _ row: Int, _ kind: Booking.Kind,
                                _ meta: [String], booked: Int,
                                traveler: String = "Traveler 1") -> Booking {
        let on = trip.itinerary[day - 1]
        let s = on.segments[row]
        return Booking(id: s.id, kind: kind, title: s.title, meta: meta,
                       trip: trip.id, code: s.code, detail: s.subtitle,
                       address: trip.place, confirmed: s.confirmed,
                       traveler: traveler, booked: booked, travel: on.monthDay, at: s.at)
    }

    private static var onOaxaca: [Booking] {
        [
            booking(oaxaca, 1, 0, .flight, ["American Airlines", "April 21"], booked: 302),
            booking(oaxaca, 1, 1, .hotel, ["April 21-May 2"], booked: 215),
            booking(oaxaca, 2, 0, .activity, ["April 22"], booked: 410, traveler: "Traveler 2"),
            booking(oaxaca, 12, 1, .flight, ["American Airlines", "May 2"], booked: 303),
        ]
    }

    private static var onJapan: [Booking] {
        [
            booking(japan, 1, 0, .flight, ["Japan Airlines", "Sep 3"], booked: 118),
            booking(japan, 30, 0, .hotel, ["Oct 2-6"], booked: 126, traveler: "Traveler 2"),
        ]
    }

    // MARK: Building

    private static let calendar = Calendar(identifier: .gregorian)

    private static func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    private static func text(_ date: Date, _ format: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = format
        return formatter.string(from: date)
    }

    /// `plan` is keyed by the day of the trip; the rest are empty. `today` is
    /// that day too, when the trip is under way.
    private static func days(from start: Date, count: Int, today: Int? = nil,
                             plan: [Int: (String, [Segment])]) -> [Day] {
        var place = ""
        return (1...count).map { n in
            let date = calendar.date(byAdding: .day, value: n - 1, to: start)!
            // A day with nothing on it is wherever the last one left you.
            let here = plan[n]?.0 ?? String(place.split(separator: "/").last ?? "")
            place = here
            let parts = calendar.dateComponents([.month, .day], from: date)
            return Day(number: "\(n)", date: text(date, "EEEE, MMMM d"), place: here,
                       segments: plan[n]?.1 ?? [],
                       monthDay: parts.month! * 100 + parts.day!,
                       isPast: today.map { n < $0 } ?? false,
                       isToday: n == today)
        }
    }

    private static func row(_ kind: Segment.Kind, _ title: String, _ code: String?,
                            _ subtitle: String?, _ confirmed: Bool,
                            _ latitude: Double? = nil, _ longitude: Double? = nil,
                            ink: Color = Palette.rowTitle) -> Segment {
        var at: CLLocationCoordinate2D?
        if let latitude, let longitude {
            at = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        return Segment(kind: kind, title: title, code: code, subtitle: subtitle,
                       confirmed: confirmed, titleInk: ink, at: at)
    }
}
