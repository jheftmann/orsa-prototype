import Foundation

/// What the booking sheet shows. Built from an itinerary segment or from an
/// unassigned booking; the values are mock data.
struct BookingDetail: Identifiable {
    struct Field: Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }
    struct Group: Identifiable {
        let title: String
        let fields: [Field]
        var id: String { title }
    }

    let id: UUID
    let title: String
    let confirmation: String
    var trip: String
    let traveler: String
    let type: String
    let confirmed: Bool
    /// Typed segments have no email behind them.
    let hasEmail: Bool
    let groups: [Group]

    init(segment: Segment, trip: String, typed: Bool, place: String) {
        id = segment.id
        title = segment.title
        confirmation = typed ? "–" : "QXK7PL"
        self.trip = trip
        traveler = "Traveler 1"
        type = switch segment.kind {
        case .flight: "Travel"
        case .stay: "Stays"
        case .activity: "Activities"
        }
        confirmed = segment.confirmed
        hasEmail = !typed
        // An activity's second line is its address.
        groups = Self.groups(segment.kind, code: segment.code, typed: typed,
                             address: segment.kind == .activity ? segment.subtitle ?? place : place)
    }

    init(booking: Booking, trip: String) {
        id = booking.id
        title = booking.title
        confirmation = "QXK7PL"
        self.trip = trip
        traveler = booking.traveler
        type = booking.type
        confirmed = booking.confirmed
        hasEmail = true
        groups = Self.groups(booking.segmentKind, code: booking.code, typed: false,
                             address: booking.address)
    }

    private static func groups(_ kind: Segment.Kind, code: String?, typed: Bool,
                               address: String) -> [Group] {
        let airline = ["AM": "Aeroméxico", "DL": "Delta", "JL": "Japan Airlines",
                       "TP": "TAP"][String((code ?? "").prefix(2))] ?? "American Airlines"
        func group(_ title: String, _ pairs: [(String, String)]) -> Group {
            Group(title: title,
                  fields: pairs.map { Field(label: $0.0, value: typed ? "" : $0.1) })
        }
        return switch kind {
        case .flight: [
            group("Flight", [("Airline", airline), ("Flight", code ?? "AA2656"),
                             ("Departs", "12:21"), ("Arrives", "17:05")]),
            group("Seat", [("Cabin", "Main"), ("Seat", "14C"),
                           ("Terminal", "4"), ("Gate", "46B")]),
        ]
        case .stay: [
            group("Stay", [("Check in", "15:00"), ("Check out", "11:00"),
                           ("Nights", "3"), ("Room", "Ocean suite")]),
            group("Property", [("Address", address), ("Phone", "+1 310 000 0000"),
                               ("Guests", "2"), ("Rate", "Flexible")]),
        ]
        case .activity: [
            group("Details", [("Time", "10:00"), ("Address", address),
                              ("Guests", "2"), ("Notes", "Bring the tickets")]),
        ]
        }
    }
}
