import SwiftUI
import Observation

/// A layer that dims the page. Outside the path: it never appears in the
/// breadcrumb, and going anywhere closes it.
enum SheetKind: Hashable {
    case filter(FilterKind)
    case tripSettings
    case confirmDelete
}

enum FilterKind: String, CaseIterable {
    case type, status, traveler

    var options: [String] {
        switch self {
        case .type: ["Travel", "Stays", "Activities"]
        case .status: ["Confirmed", "Not confirmed"]
        // Mock segments have no traveler, so this one filters nothing.
        case .traveler: ["Traveler 1", "Traveler 2"]
        }
    }
}

/// Where the user is.
///
/// A path, not a set of flags. The prototype previously used three independent
/// booleans, which describe eight states, most of them meaningless. More
/// importantly `trip` is reachable from both home and the archive, so the
/// breadcrumb has to render the route *taken* — a parent pointer cannot.
enum Route: Hashable {
    case home
    case trips
    case settings
    case bookings
    case trip(UUID)

    /// The breadcrumb label. `Orsa / Mexico City Trip`.
    var crumb: String {
        switch self {
        case .home: "Orsa"
        case .trips: "All trips"
        case .settings: "Account"
        case .bookings: "Bookings"
        case .trip(let id): Mock.trips.first { $0.id == id }?.name ?? "Trip"
        }
    }

    /// Pages that arrive from the right. Home and trip are the vertical pair
    /// the prototype was built to study, and keep their own movement.
    var isPushed: Bool {
        switch self {
        case .trips, .settings, .bookings: true
        case .home, .trip: false
        }
    }
}

/// Navigation state. A reference type because writing to `@State` from an
/// escaping closure held by a child view proved unreliable here — the write
/// landed but never invalidated the view.
@Observable
final class Nav {
    /// Last element is the current page; everything before it is a crumb the
    /// user can tap back to. Never empty.
    private(set) var path: [Route] = [.home]

    var adding = false
    var draft = ""

    private(set) var sheets: [SheetKind] = []
    private(set) var filters: [FilterKind: Set<String>] = [:]
    private var deleted: Set<UUID> = []

    var trips: [Trip] { Mock.trips.filter { !deleted.contains($0.id) } }

    func present(_ sheet: SheetKind) {
        if !sheets.contains(sheet) { sheets.append(sheet) }
    }

    func dismissSheet() { _ = sheets.popLast() }
    func dismissSheets() { sheets = [] }

    func isCovered(_ sheet: SheetKind) -> Bool {
        sheets.contains(sheet) && sheets.last != sheet
    }

    func apply(_ kind: FilterKind, _ choice: Set<String>) {
        filters[kind] = choice
        dismissSheet()
    }

    /// Does this segment survive the applied filters? An empty filter passes all.
    func shows(_ segment: Segment) -> Bool {
        let type = switch segment.kind {
        case .flight: "Travel"
        case .stay: "Stays"
        case .activity: "Activities"
        }
        let status = segment.confirmed ? "Confirmed" : "Not confirmed"
        func passes(_ kind: FilterKind, _ value: String) -> Bool {
            let chosen = filters[kind] ?? []
            return chosen.isEmpty || chosen.contains(value)
        }
        return passes(.type, type) && passes(.status, status)
    }

    /// Lands on home: the page being looked at no longer exists.
    func deleteOpenTrip() {
        if let trip = openTrip { deleted.insert(trip.id) }
        dismissSheets()
        popToRoot()
    }

    var current: Route { path.last ?? .home }

    /// The open trip, if the current page is one.
    var openTrip: Trip? {
        guard case .trip(let id) = current else { return nil }
        return Mock.trips.first { $0.id == id }
    }

    /// Navigating to somewhere already on the path pops back to it rather than
    /// pushing a second copy, so home → trip → Orsa cannot leave two `home`
    /// crumbs behind.
    func go(to route: Route) {
        if case .trip = route { filters = [:] }
        if let i = path.firstIndex(of: route) {
            path.removeSubrange((i + 1)...)
        } else {
            path.append(route)
        }
    }

    /// Tapping a crumb. The last crumb is the current page and inert.
    func pop(toCrumb i: Int) {
        guard i >= 0, i < path.count - 1 else { return }
        path.removeSubrange((i + 1)...)
    }

    /// Deleting the trip you are looking at invalidates the page you are on,
    /// so it lands on home rather than popping one step — a deep-linked
    /// arrival has no path to pop at all.
    func popToRoot() { path = [.home] }
}
