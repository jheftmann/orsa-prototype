import SwiftUI
import Observation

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
