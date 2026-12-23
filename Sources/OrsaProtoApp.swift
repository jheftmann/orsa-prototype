import SwiftUI
import Observation

@main
struct OrsaProtoApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                // Backgrounds here are hardcoded light (white cards, wireframe
                // colours) while text defaulted to .primary, so in dark mode the
                // labels turned white on a light card and vanished. There is no
                // dark variant in the design yet, so declare light rather than
                // hand-colour every label. Revisit when the design system gets a
                // real dark mode.
                .preferredColorScheme(.light)
        }
    }
}

/// Owns the header so it is one persistent view across every screen — that's
/// what keeps "All trips" stationary while the rest of the breadcrumb fades in.
/// It also sits on the background layer, behind the cards, so cards can scroll
/// over it. The add button lives here too, so it can travel continuously
/// between the screen corner and the create sheet.
struct RootView: View {
    @State private var nav = Nav()
    @State private var keyboard = Keyboard()
    @State private var screen = ScreenWatcher()
    @Environment(\.scenePhase) private var scenePhase

    /// UIHostingController translates the whole root upward when the keyboard
    /// appears, and `.ignoresSafeArea(.keyboard)` does not prevent it. Measured
    /// here so it can be cancelled out, leaving the header genuinely fixed.
    @State private var hostShift: CGFloat = 0

    var body: some View {
        // Re-renders once the key window exists so `Screen` stops reporting
        // fallback insets.
        let _ = screen.generation
        let size = Screen.size
        let headerBottom = Screen.top + 56
        let open = nav.openTrip
        let isOpen = open != nil
        // Any page that arrives from the right. The home/trip pair keeps its
        // own vertical movement; these slide the whole pair out of the way.
        let pushed = nav.current.isPushed

        // Account is the one page with nothing to add.
        let hidesAdd = nav.current == .settings

        ZStack(alignment: .topLeading) {
            // Sibling of the content, so cancelling the shift below can't feed
            // back into this measurement.
            GeometryReader { g in
                Color.clear.onChange(of: g.frame(in: .global).minY, initial: true) { _, y in
                    hostShift = y
                }
            }
            .allowsHitTesting(false)

            ZStack(alignment: .topLeading) {
            // Everything a sheet dims, grouped so it can be blurred as one.
            ZStack(alignment: .topLeading) {
            Palette.pageBG

            Header(safeTop: Screen.top,
                   crumbs: nav.path.map(nav.crumb),
                   onCrumb: { i in changeView { nav.pop(toCrumb: i) } },
                   onAvatar: { changeView { nav.go(to: .settings) } })
                // Every page but a trip draws a rule under the nav.
                .overlay(alignment: .bottom) {
                    Rectangle().fill(Palette.hairline).frame(height: 1)
                        .opacity(isOpen ? 0 : 1)
                }
                .animation(Layout.push, value: pushed)
                .animation(Layout.present, value: isOpen)

            // Content slides left as Settings pushes in over it.
            home(size: size, headerBottom: headerBottom, isOpen: isOpen)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by the pushed page, which reads as them
                // scaling rather than physically leaving.
                .offset(x: pushed ? -size.width : 0)
                .animation(Layout.push, value: pushed)

            detail(open: open, size: size, headerBottom: headerBottom,
                   isOpen: isOpen)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by Settings, which reads as them scaling
                // rather than physically leaving.
                .offset(x: pushed ? -size.width : 0)
                .animation(Layout.push, value: pushed)

            // Mounted explicitly rather than switched inside one slot. A
            // `switch` in a @ViewBuilder helper let SwiftUI reuse the child
            // and stop re-invoking the builder: the page's offset animated
            // with current state while its *content* stayed stale, so Trips
            // slid in showing Settings. Same failure as the sheet stack in
            // TripDetailView, same fix — park each one off-screen instead.
            TripsView(upcoming: nav.trips, earlier: nav.earlierTrips, archived: nav.archived,
                      width: size.width, screenH: size.height,
                      headerBottom: headerBottom,
                      onOpen: { trip in changeView { nav.go(to: .trip(trip.id)) } })
                .offset(x: nav.current == .trips ? 0 : size.width)
                .allowsHitTesting(nav.current == .trips)
                .animation(Layout.push, value: nav.current)

            BookingsView(nav: nav, width: size.width, screenH: size.height,
                         headerBottom: headerBottom)
                .offset(x: nav.current == .bookings ? 0 : size.width)
                .allowsHitTesting(nav.current == .bookings)
                .animation(Layout.push, value: nav.current)

            SettingsView(width: size.width, screenH: size.height,
                         headerBottom: headerBottom, keyboard: keyboard)
                .offset(x: nav.current == .settings ? 0 : size.width)
                .allowsHitTesting(nav.current == .settings)
                .animation(Layout.push, value: nav.current)

            addButton
                .offset(x: size.width - Layout.gutter - addWidth,
                        y: size.height - Screen.bottom - Layout.gutter - Layout.addButton)
                .opacity(hidesAdd && !nav.toast ? 0 : 1)
                .allowsHitTesting(!hidesAdd && !nav.toast)
                .animation(Layout.slide, value: nav.toast)
                .animation(Layout.slide, value: nav.addLabel)
                .animation(Layout.push, value: pushed)
            }
            .blur(radius: nav.sheets.isEmpty ? 0 : Layout.scrimBlur)
            // Behind the blur so its soft edges never show the window.
            .background(Palette.pageBG)
            .animation(.easeOut(duration: 0.25), value: nav.sheets.isEmpty)

            SheetHost(nav: nav, size: size, keyboard: keyboard,
                      headerBottom: headerBottom)
            }
            .environment(nav)
            .frame(width: size.width, height: size.height, alignment: .topLeading)
            // Cancel the hosting controller's keyboard translation so the header
            // stays genuinely fixed. Card compression is applied separately.
            .offset(y: -hostShift)
            // The probe reports the shift's *final* value immediately, while the
            // system translates over the keyboard's animation. Correcting
            // instantly therefore snaps a full screen-shift ahead of it for one
            // frame. Ride the same clock instead.
            .animation(.easeOut(duration: keyboard.duration), value: hostShift)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea(.container, edges: .all)
        // Without this, SwiftUI shoves the whole root up when the keyboard opens.
        // The sheet is positioned from `Keyboard.height` instead.
        .ignoresSafeArea(.keyboard, edges: .bottom)
        // `.background` only: pulling down Control Centre or peeking at the app
        // switcher is not leaving.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { nav.greet() }
        }
        // The clock runs only while home is in front of someone.
        .task(id: scenePhase == .active && nav.current == .home && nav.greeting) {
            guard scenePhase == .active, nav.current == .home, nav.greeting,
                  (try? await Task.sleep(for: Layout.greeting)) != nil else { return }
            nav.settle()
        }
    }

    private func home(size: CGSize, headerBottom: CGFloat, isOpen: Bool) -> some View {
        HomeView(width: size.width,
                 screenH: size.height,
                 headerBottom: headerBottom,
                 trips: nav.trips,
                 hasArchive: !nav.earlierTrips.isEmpty,
                 bookings: nav.unassigned,
                 onBooking: nav.open,
                 onAssign: nav.askToAssign,
                 onBookings: { changeView { nav.go(to: .bookings) } },
                 onOpen: { trip in changeView { nav.go(to: .trip(trip.id)) } },
                 onArchive: { changeView { nav.go(to: .trips) } },
                 onPlan: nav.addFromButton)
            .opacity(isOpen ? 0 : 1)
            .allowsHitTesting(!isOpen)
            .animation(Layout.present, value: isOpen)
    }

    private func detail(open: Trip?, size: CGSize, headerBottom: CGFloat,
                        isOpen: Bool) -> some View {
        // Always mounted, parked off the bottom when closed. Animating a plain
        // offset is far more predictable than relying on insertion transitions.
        TripDetailView(trip: open ?? nav.shownTrip ?? Mock.newYork,
                       width: size.width,
                       screenH: size.height,
                       headerBottom: headerBottom,
                       isArchived: nav.archived.contains(open?.id ?? nav.shownTrip?.id ?? UUID()),
                       onMeta: nav.present)
            .offset(y: isOpen ? 0 : size.height)
            .allowsHitTesting(isOpen)
            .animation(Layout.present, value: isOpen)
    }

    private var addWidth: CGFloat {
        nav.toast || nav.addLabel != nil ? Layout.toastWidth : Layout.addButton
    }

    /// The add button: a plain +, a labelled pill, or "Added!".
    private var addButton: some View {
        ZStack {
            Capsule().fill(nav.toast ? Palette.added : Palette.textDefault)
            HStack(spacing: 8) {
                Image("icon-plus-fab").renderingMode(.template)
                if let label = nav.addLabel {
                    Text(label).font(Typeface.display(14)).fixedSize()
                }
            }
            .foregroundStyle(.white)
            .opacity(nav.toast ? 0 : 1)
            Text("Added!")
                .font(Typeface.display(14))
                .foregroundStyle(.white)
                .fixedSize()
                .opacity(nav.toast ? 1 : 0)
        }
            .frame(width: addWidth, height: Layout.addButton)
            // The label fades out inside the shrinking pill, not past it.
            .clipShape(Capsule())
            .contentShape(Capsule())
            .onTapGesture { nav.addFromButton() }
    }

    /// Any change of view dismisses whatever sheet is up.
    private func changeView(_ change: () -> Void) {
        nav.dismissSheets()
        change()
    }
}

/// `c/nav` — one persistent header, on every page.
///
/// It is not re-created per screen; it renders the path. Earlier crumbs are
/// muted and tappable, the current one is black and inert, separated by `/`:
///
///     Orsa / Mexico City Trip
///
/// This replaces the old fixed `← All trips`, which assumed a trip has one
/// parent. It does not — a trip is reachable from home and from the archive.
struct Header: View {
    let safeTop: CGFloat
    let crumbs: [String]
    var onCrumb: (Int) -> Void
    var onAvatar: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            trail
                // Stop short of the avatar: 32 wide plus a 12 gap.
                .padding(.trailing, 44)
                .offset(y: DesignY.capTop(80, Self.crumbSize))

            Image("avatar")
                .resizable().scaledToFill()
                .frame(width: 32, height: 32)
                .clipShape(Circle())
                .contentShape(Circle())
                .offset(y: DesignY.fromTop(73))          // avatar box 73..105
                .onTapGesture(perform: onAvatar)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Layout.margin)
        .frame(height: DesignY.fromTop(118))
        .background(Palette.pageBG)
    }

    private static let crumbSize: CGFloat = 28

    /// An HStack rather than one concatenated `Text`, because each crumb needs
    /// its own tap target.
    private var trail: some View {
        // The longest name after "Orsa" gives way, so "Account" is never the
        // one cut off behind a trip's name.
        let shrinks = crumbs.indices.dropFirst().max { crumbs[$0].count < crumbs[$1].count }

        return HStack(spacing: 4) {
            ForEach(Array(crumbs.enumerated()), id: \.offset) { i, crumb in
                if i > 0 {
                    Text("/").foregroundStyle(Palette.textMuted)
                }
                Text(crumb)
                    .foregroundStyle(i == crumbs.count - 1 ? Palette.textDefault
                                                         : Palette.textMuted)
                    .fixedSize(horizontal: i != shrinks, vertical: false)
                    .contentShape(Rectangle())
                    .onTapGesture { onCrumb(i) }
            }
            Spacer(minLength: 0)
        }
        .font(Typeface.display(Self.crumbSize))
        .lineLimit(1)
    }
}

/// `Frame 46` — location, span, and the calendar/share icons.
struct TripMeta: View {
    let trip: Trip
    let isArchived: Bool
    var onOpen: (SheetKind) -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            HStack(spacing: 8) {
                Text(trip.place)
                    .foregroundStyle(Palette.rowTitle)
                if isArchived {
                    Text("Archived")
                        .font(Typeface.display(10))
                        .foregroundStyle(Palette.changed)
                        .padding(.horizontal, 4)
                        .frame(height: 15)
                        .overlay(RoundedRectangle(cornerRadius: 4)
                            .strokeBorder(Palette.changed, lineWidth: 1))
                }
            }
            .offset(y: DesignY.capTop(120, 14))

            (Text(trip.span).foregroundStyle(Palette.rowTitle)
             // A trip made just now has no dates to count.
             + Text(trip.span == "Dates to come" ? "" : "   \(trip.itinerary.count) days")
                 .foregroundStyle(Palette.metaDim))
                .offset(y: DesignY.capTop(138, 14))

            HStack(spacing: 12) {
                icon("icon-calendar", opens: .calendar)
                icon("icon-share", opens: .share)
                icon("icon-settings", opens: .tripSettings)
            }
            .foregroundStyle(Palette.iconStroke)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .offset(y: DesignY.fromTop(126))             // icon row 126..142
        }
        .font(Typeface.display(14))
        .tracking(0.28)
        .padding(.horizontal, Layout.margin)
    }

    private func icon(_ name: String, opens sheet: SheetKind) -> some View {
        Image(name).renderingMode(.template)
            .contentShape(Rectangle().inset(by: -6))
            .onTapGesture { onOpen(sheet) }
    }
}
