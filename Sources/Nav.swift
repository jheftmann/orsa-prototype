import SwiftUI
import Observation

/// A layer that dims the page. Outside the path: it never appears in the
/// breadcrumb, and going anywhere closes it.
enum SheetKind: Hashable {
    case filter(FilterKind)
    case tripSettings
    case confirmDelete
    case add
    case booking
    case bookingEmail
    case assign
    case sort
    case search
    case share
    case shareItinerary
    case collaborate
    case calendar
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

/// What a delete confirmation is about.
enum Deletion { case trip, booking }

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
    private(set) var path: [Route] = [.home] {
        // Leaving a page uses up its greeting, however far into it you were.
        didSet {
            guard let old = oldValue.last, old != current else { return }
            settle(old)
        }
    }
    /// Home shows the add button with its label once each time the app is
    /// opened, then leaves it a plain +.
    private(set) var greeting = true
    /// The same for the first trip page: once, not once per trip.
    private(set) var tripGreeting = true

    private(set) var sheets: [SheetKind] = []
    /// The trip page's sheet that is up.
    var panel = Panel.itinerary
    /// The eye in the filter bar: whether dates with nothing on them show.
    var showsEmptyDays = false
    /// Set by pulling the itinerary down on a trip under way (793:28423).
    var showsPastDays = false
    private var lastTrip: UUID?
    private var renamed: [UUID: String] = [:]
    /// Notices closed with their ×, by trip.
    private var dismissed: [UUID: Set<Int>] = [:]
    private var collaborators: [UUID: [String]] = [:]
    private(set) var filters: [FilterKind: Set<String>] = [:]
    /// Bookings keeps its own filters, sort and search.
    private(set) var bookingFilters: [FilterKind: Set<String>] = [:]
    private(set) var sort = BookingSort.newest
    var search = ""
    /// The booking the "Add to a trip" sheet is about.
    private(set) var assigning: Booking?
    /// Set while a new trip is being typed to hold that booking.
    private(set) var holding: Booking?
    /// Bookings moved to a trip in this run, booking to trip.
    private var assigned: [UUID: UUID] = [:]
    private var deleted: Set<UUID> = []
    private(set) var archived: Set<UUID> = []
    private var created: [Trip] = []
    /// Segments typed into "Add to this trip", by trip then day.
    private var added: [UUID: [UUID: [Segment]]] = [:]
    /// The "Added!" pill the add button turns into.
    private(set) var toast = false

    /// Everything that still exists, newest first. All trips shows these.
    var allTrips: [Trip] {
        (created + Mock.trips).filter { !deleted.contains($0.id) }.map {
            var trip = $0
            trip.name = renamed[trip.id] ?? trip.name
            return trip
        }
    }
    /// Still to come. Home shows these.
    var trips: [Trip] { allTrips.filter { !$0.isPast && !archived.contains($0.id) } }
    /// Past and archived.
    var earlierTrips: [Trip] { allTrips.filter { $0.isPast || archived.contains($0.id) } }

    /// What the trip page draws: the open trip, or the one just left, so the
    /// page keeps its contents while it slides away.
    var shownTrip: Trip? { openTrip ?? allTrips.first { $0.id == lastTrip } }

    var isOpenTripOver: Bool {
        guard let trip = shownTrip else { return false }
        return trip.isPast || archived.contains(trip.id)
    }

    /// Nothing on the itinerary at all, filters aside.
    var isOpenTripEmpty: Bool {
        shownTrip.map { $0.itinerary.allSatisfy { segments(on: $0).isEmpty } } ?? false
    }

    /// The dates to list and what is on each. Days already gone by wait for a
    /// pull on a trip that is under way; empty ones wait for the eye.
    var listedDays: [(day: Day, segments: [Segment])] {
        (shownTrip?.itinerary ?? []).compactMap { day in
            let rows = segments(on: day).filter(shows)
            return (day.isPast && !showsPastDays) || (rows.isEmpty && !showsEmptyDays) ? nil : (day, rows)
        }
    }

    /// One per place, following the filters.
    var pins: [Segment] {
        var seen: Set<String> = []
        return (shownTrip?.itinerary ?? []).flatMap { segments(on: $0) }.filter(shows).filter {
            guard let at = $0.at else { return false }
            return seen.insert("\(at.latitude),\(at.longitude)").inserted
        }
    }

    /// What the add button says; nil leaves it a plain +.
    var addLabel: String? {
        switch current {
        case .home: greeting ? "Create a trip" : nil
        case .trips: "Create a trip"
        case .trip: tripGreeting ? "Start planning" : nil
        case .settings, .bookings: nil
        }
    }

    var notices: [Notice] {
        guard let trip = shownTrip, !isOpenTripOver else { return [] }
        return (Mock.notices[trip.id] ?? []).filter { !(dismissed[trip.id] ?? []).contains($0.id) }
    }

    func dismiss(_ notice: Notice) {
        if let id = openTrip?.id { dismissed[id, default: []].insert(notice.id) }
    }

    func rename(_ name: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if let id = openTrip?.id, !name.isEmpty { renamed[id] = name }
    }

    var openCollaborators: [String] {
        guard let id = openTrip?.id else { return [] }
        return collaborators[id] ?? ["Traveler 1", "Traveler 2"]
    }

    func setCollaborators(_ names: [String]) {
        if let id = openTrip?.id { collaborators[id] = names }
    }

    /// The booking in the sheet. Kept after closing so it doesn't blank mid-slide.
    private(set) var booking: BookingDetail?
    private(set) var deleting = Deletion.trip
    private var deletedBookings: Set<UUID> = []
    private var edits: [UUID: [String: String]] = [:]

    /// A booking whose trip is deleted goes back to unassigned.
    var bookings: [Booking] {
        Mock.bookings.filter { !deletedBookings.contains($0.id) }.map {
            var booking = $0
            booking.trip = assigned[booking.id] ?? booking.trip
            if let trip = booking.trip, deleted.contains(trip) { booking.trip = nil }
            return booking
        }
    }
    var unassigned: [Booking] { bookings.filter { $0.trip == nil } }

    func tripName(_ id: UUID?) -> String {
        allTrips.first { $0.id == id }?.name ?? "Unassigned"
    }

    /// The Bookings list in its sort order, narrowed by the search.
    var found: [Booking] {
        let terms = search.split(separator: " ")
        let hits = bookings.filter { booking in
            let text = ([booking.title, booking.code ?? "", booking.type, booking.category,
                         tripName(booking.trip)] + booking.meta).joined(separator: " ")
            return terms.allSatisfy { text.localizedStandardContains($0) }
        }
        return switch sort {
        case .newest: hits
        case .booked: hits.sorted { $0.booked < $1.booked }
        case .travel: hits.sorted { $0.travel < $1.travel }
        }
    }

    /// Filtering or searching turns the Bookings grid into a list.
    var isNarrowed: Bool { !search.isEmpty || bookingFilters.values.contains { !$0.isEmpty } }

    var activeFilters: [FilterKind: Set<String>] {
        current == .bookings ? bookingFilters : filters
    }

    func open(_ segment: Segment) {
        let typed = added.values.flatMap(\.values).joined().contains { $0.id == segment.id }
        // A booking assigned here is in `added` too, but it has its own details.
        if typed, let assigned = bookings.first(where: { $0.id == segment.id }) {
            return open(assigned)
        }
        booking = BookingDetail(segment: segment, trip: openTrip?.name ?? "", typed: typed,
                                place: openTrip?.place ?? "")
        present(.booking)
    }

    func open(_ unassigned: Booking) {
        booking = BookingDetail(booking: unassigned, trip: tripName(unassigned.trip))
        present(.booking)
    }

    func askToAssign(_ booking: Booking) {
        assigning = booking
        present(.assign)
    }

    func assign(to trip: UUID) {
        guard let moving = assigning else { return }
        assigned[moving.id] = trip
        for (other, days) in added {
            added[other] = days.mapValues { $0.filter { $0.id != moving.id } }
        }
        // On its own date; outside the trip's dates, on the first day still ahead.
        if let itinerary = allTrips.first(where: { $0.id == trip })?.itinerary,
           let day = itinerary.first(where: { $0.monthDay == moving.travel })
            ?? itinerary.first(where: { !$0.isPast }) {
            added[trip, default: [:]][day.id, default: []].append(moving.segment)
        }
        if booking?.id == moving.id { booking?.trip = tripName(trip) }
        dismissSheet()
        flash()
    }

    /// "Create a new trip" on the assign sheet: type it, and the booking goes in.
    func createTripForAssigning() {
        holding = assigning
        present(.add)
    }

    /// Arms the greetings again, for the next time the app is opened.
    func greet() {
        greeting = true
        tripGreeting = true
    }

    /// The page in front, while its greeting is still up.
    var greetingPage: Route? {
        switch current {
        case .home: greeting ? current : nil
        case .trip: tripGreeting ? current : nil
        default: nil
        }
    }

    /// The greeting has had its time.
    func settle(_ page: Route) {
        switch page {
        case .home: greeting = false
        case .trip: tripGreeting = false
        default: break
        }
    }

    func addFromButton() {
        holding = nil
        present(.add)
    }

    /// The add button reads "Added!" for a moment.
    private func flash() {
        toast = true
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.8))
            toast = false
        }
    }

    func edit(_ id: UUID, _ key: String) -> String? { edits[id]?[key] }
    func save(_ id: UUID, _ key: String, _ value: String?) { edits[id, default: [:]][key] = value }

    func askToDelete(_ what: Deletion) {
        deleting = what
        present(.confirmDelete)
    }

    func confirmDeletion() {
        switch deleting {
        case .trip: deleteOpenTrip()
        case .booking:
            if let booking { deletedBookings.insert(booking.id) }
            dismissSheets()
        }
    }

    func crumb(_ route: Route) -> String {
        if case .trip(let id) = route { return allTrips.first { $0.id == id }?.name ?? "Trip" }
        return route.crumb
    }

    func segments(on day: Day) -> [Segment] {
        guard let id = shownTrip?.id else { return day.segments }
        // Anything moved to a trip in this run is listed under `added`.
        let base = day.segments.filter { assigned[$0.id] == nil }
        return (base + (added[id]?[day.id] ?? [])).filter { !deletedBookings.contains($0.id) }
    }

    /// Stands in for the server reading a typed sentence.
    func create(from text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if let waiting = holding {
            addTrip(text)
            assigning = waiting
            holding = nil
            assign(to: created[0].id)
        } else {
            if let trip = openTrip { addSegment(text, to: trip) } else { addTrip(text) }
            flash()
        }
        dismissSheets()
    }

    private func addSegment(_ text: String, to trip: Trip) {
        let ahead = trip.itinerary.filter { !$0.isPast }
        guard let day = ahead.first(where: {
            text.localizedCaseInsensitiveContains($0.date.prefix { $0 != "," })
        }) ?? ahead.first else { return }
        let weekday = String(day.date.prefix { $0 != "," })
        let plain = text.replacingOccurrences(of: " on " + weekday, with: "",
                                              options: .caseInsensitive)
        let parts = plain.components(separatedBy: " at ")
        let segment = Segment(kind: .activity,
                              title: parts.count > 1 ? parts[1] : plain,
                              code: nil,
                              subtitle: parts.count > 1 ? parts[0] : nil,
                              confirmed: false,
                              titleInk: Palette.rowTitle)
        added[trip.id, default: [:]][day.id, default: []].append(segment)
        filters = [:]
    }

    private func addTrip(_ text: String) {
        let place = text.components(separatedBy: " to ").dropFirst().joined(separator: " to ")
            .split(separator: " ").first { $0.first?.isUppercase == true }
        created.insert(Trip(name: place.map { "\($0) Trip" } ?? "New Trip",
                            dates: "Dates to come", lead: "Your", tail: "is coming up",
                            days: "soon", soonness: .later,
                            place: place.map(String.init) ?? "", span: "Dates to come",
                            itinerary: [Day(number: "1", date: "Date to come",
                                            place: place.map(String.init) ?? "", segments: [])]),
                       at: 0)
    }

    func archiveOpenTrip() {
        guard let trip = openTrip else { return }
        archived.insert(trip.id)
        dismissSheets()
        path = [.home, .trips]
    }

    func unarchiveOpenTrip() {
        if let trip = openTrip { archived.remove(trip.id) }
        dismissSheets()
    }

    func present(_ sheet: SheetKind) {
        if !sheets.contains(sheet) { sheets.append(sheet) }
    }

    func dismissSheet() { _ = sheets.popLast() }
    func dismissSheets() { sheets = [] }

    /// A chevron row opens its page inside the sheet it sits on, not over it.
    private static func isPage(_ child: SheetKind, of parent: SheetKind) -> Bool {
        switch (parent, child) {
        case (.share, .collaborate), (.share, .shareItinerary),
             (.assign, .add), (.booking, .assign): true
        default: false
        }
    }

    /// The stack cut into sheets: each a first page and any opened from it.
    private var stacks: [[SheetKind]] {
        sheets.reduce(into: []) { stacks, sheet in
            if let last = stacks.last?.last, Self.isPage(sheet, of: last) {
                stacks[stacks.count - 1].append(sheet)
            } else {
                stacks.append([sheet])
            }
        }
    }

    /// The pages of the sheet that starts with `root`; empty if it isn't up.
    func pages(_ root: SheetKind) -> [SheetKind] { stacks.first { $0.first == root } ?? [] }

    /// Closes the top sheet, however deep into it you are.
    func closeSheet() { sheets.removeLast(stacks.last?.count ?? 0) }

    /// A confirmation takes over: whatever asked for it drops away, and comes
    /// back on Cancel. Other layers stack.
    func isShowing(_ sheet: SheetKind) -> Bool {
        !pages(sheet).isEmpty && (sheet == .confirmDelete || sheets.last != .confirmDelete)
    }

    func isCovered(_ sheet: SheetKind) -> Bool {
        isShowing(sheet) && stacks.last?.first != sheet
    }

    func apply(_ kind: FilterKind, _ choice: Set<String>) {
        if current == .bookings { bookingFilters[kind] = choice } else { filters[kind] = choice }
        dismissSheet()
    }

    func apply(_ choice: BookingSort) {
        sort = choice
        dismissSheet()
    }

    /// Non-matching bookings stay in the list, faded.
    func matches(_ booking: Booking) -> Bool {
        let status = booking.confirmed ? "Confirmed" : "Not confirmed"
        func passes(_ kind: FilterKind, _ value: String) -> Bool {
            let chosen = bookingFilters[kind] ?? []
            return chosen.isEmpty || chosen.contains(value)
        }
        return passes(.type, booking.type) && passes(.status, status)
            && passes(.traveler, booking.traveler)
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
        return allTrips.first { $0.id == id }
    }

    /// Navigating to somewhere already on the path pops back to it rather than
    /// pushing a second copy, so home → trip → Orsa cannot leave two `home`
    /// crumbs behind.
    func go(to route: Route) {
        if case .trip(let id) = route {
            lastTrip = id
            filters = [:]
            panel = .itinerary
            showsEmptyDays = false
            showsPastDays = false
        }
        if route == .bookings {
            bookingFilters = [:]
            sort = .newest
            search = ""
        }
        if route == .settings {
            // Account is its own area, not inside whatever you were looking at.
            path = [.home, .settings]
        } else if let i = path.firstIndex(of: route) {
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
