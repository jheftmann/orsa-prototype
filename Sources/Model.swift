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

    /// How fast top slivers slide up relative to the expanded card's scroll.
    /// 0 = they hold position, 1 = they track the card exactly. Tunable.
    static let sliverParallax: CGFloat = 0.5
}

struct Trip: Identifiable {
    let id = UUID()
    let name: String
    let dates: String
}

enum Mock {
    static let trips = [Trip(name: "Trip 1", dates: "Mar 14 – Mar 22")]

    static let notifications = [
        ("Flight delayed", "AA118 now departs 4:35 PM, gate B12"),
        ("Check-in open", "Hotel Kabuki check-in opens at 3:00 PM"),
        ("Gap detected", "No transport booked between airport and hotel"),
        ("Price drop", "Your return flight dropped $84"),
        ("Reminder", "Passport expires within 6 months of travel"),
        ("Weather", "Rain expected Mar 16 — pack a shell"),
        ("Booking confirmed", "Dinner at Rintaro, Mar 17 at 7:30 PM"),
        ("Gap detected", "Mar 19 has no accommodation booked"),
        ("Schedule change", "Train NR402 moved 12 minutes earlier"),
        ("Collaborator", "Sam added two stops to the itinerary"),
    ]

    static let segments = [
        ("Flight", "SFO → NRT", "Mar 14 · 11:20 AM"),
        ("Transfer", "Narita Express to Tokyo Station", "Mar 15 · 3:40 PM"),
        ("Hotel", "Hotel Kabuki, 3 nights", "Mar 15 · 5:00 PM"),
        ("Dinner", "Rintaro", "Mar 17 · 7:30 PM"),
        ("Train", "Tokyo → Kyoto, Nozomi 21", "Mar 18 · 9:03 AM"),
        ("Hotel", "Ryokan Genhouin, 2 nights", "Mar 18 · 1:00 PM"),
        ("Activity", "Fushimi Inari, early morning", "Mar 19 · 6:30 AM"),
        ("Train", "Kyoto → Osaka", "Mar 20 · 11:15 AM"),
        ("Hotel", "Conrad Osaka, 1 night", "Mar 20 · 2:00 PM"),
        ("Flight", "KIX → SFO", "Mar 22 · 5:55 PM"),
    ]
}
