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
    @FocusState private var typing: Bool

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
        let adding = nav.adding

        // The sheet rides on top of the keyboard, and parks fully offscreen when closed.
        let sheetTop = adding
            ? size.height - keyboard.height - Layout.sheetHeight
            : size.height

        // Screen corner when idle; the sheet's top-right while creating.
        let buttonTop = adding
            ? sheetTop + Layout.sheetButtonInset
            : size.height - Screen.bottom - Layout.gutter - Layout.addButton

        // With the sheet open the card stack tightens toward the header: the
        // topmost card holds its position and the ones below ride up, so each
        // sliver peeks at roughly half height.
        let sliverSpacing = adding ? Layout.sliver * Layout.sheetCompression : Layout.sliver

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
                   path: nav.path,
                   onCrumb: { i in changeView { nav.pop(toCrumb: i) } },
                   onAvatar: { changeView { nav.go(to: .settings) } })
                .animation(Layout.push, value: pushed)
                .animation(Layout.present, value: isOpen)

            // Content slides left as Settings pushes in over it.
            home(headerBottom: headerBottom, isOpen: isOpen)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by the pushed page, which reads as them
                // scaling rather than physically leaving.
                .offset(x: pushed ? -size.width : 0)
                .animation(Layout.push, value: pushed)

            detail(open: open, size: size, headerBottom: headerBottom,
                   isOpen: isOpen, spacing: sliverSpacing)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by Settings, which reads as them scaling
                // rather than physically leaving.
                .offset(x: pushed ? -size.width : 0)
                .animation(Layout.push, value: pushed)
                .animation(Layout.slide, value: sliverSpacing)

            // Mounted explicitly rather than switched inside one slot. A
            // `switch` in a @ViewBuilder helper let SwiftUI reuse the child
            // and stop re-invoking the builder: the page's offset animated
            // with current state while its *content* stayed stale, so Trips
            // slid in showing Settings. Same failure as the sheet stack in
            // TripDetailView, same fix — park each one off-screen instead.
            TripsView(trips: nav.trips, width: size.width, screenH: size.height,
                      headerBottom: headerBottom,
                      onOpen: { trip in changeView { nav.go(to: .trip(trip.id)) } })
                .offset(x: nav.current == .trips ? 0 : size.width)
                .allowsHitTesting(nav.current == .trips)
                .animation(Layout.push, value: nav.current)

            BookingsView(width: size.width, screenH: size.height,
                         headerBottom: headerBottom)
                .offset(x: nav.current == .bookings ? 0 : size.width)
                .allowsHitTesting(nav.current == .bookings)
                .animation(Layout.push, value: nav.current)

            SettingsView(width: size.width, screenH: size.height,
                         headerBottom: headerBottom)
                .offset(x: nav.current == .settings ? 0 : size.width)
                .allowsHitTesting(nav.current == .settings)
                .animation(Layout.push, value: nav.current)

            AddSheet(placeholder: placeholder(isOpen),
                     width: size.width,
                     height: Layout.sheetHeight + keyboard.height,
                     text: $nav.draft,
                     isFocused: $typing,
                     onDismiss: closeSheet)
                .offset(y: sheetTop)
                .allowsHitTesting(adding)
                // Same spring as the cards — a layer moving within a view.
                .animation(Layout.slide, value: sheetTop)

            addButton
                .offset(x: size.width - Layout.gutter - Layout.addButton, y: buttonTop)
                .opacity(pushed ? 0 : 1)
                .allowsHitTesting(!pushed)
                .animation(Layout.slide, value: buttonTop)
                .animation(Layout.push, value: pushed)
            }
            .blur(radius: nav.sheets.isEmpty ? 0 : Layout.scrimBlur)
            // Behind the blur so its soft edges never show the window.
            .background(Palette.pageBG)
            .animation(.easeOut(duration: 0.25), value: nav.sheets.isEmpty)

            SheetHost(nav: nav, size: size)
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
    }

    private func placeholder(_ isOpen: Bool) -> String {
        isOpen ? "Add a segment" : "Add a trip"
    }

    private func home(headerBottom: CGFloat, isOpen: Bool) -> some View {
        HomeView(headerBottom: headerBottom,
                 trips: nav.trips,
                 onOpen: { trip in changeView { nav.go(to: .trip(trip.id)) } },
                 onArchive: { changeView { nav.go(to: .trips) } })
            .opacity(isOpen ? 0 : 1)
            .allowsHitTesting(!isOpen)
            .animation(Layout.present, value: isOpen)
    }

    private func detail(open: Trip?, size: CGSize, headerBottom: CGFloat,
                        isOpen: Bool, spacing: CGFloat) -> some View {
        // Always mounted, parked off the bottom when closed. Animating a plain
        // offset is far more predictable than relying on insertion transitions.
        TripDetailView(trip: open ?? Mock.trips[0],
                       width: size.width,
                       screenH: size.height,
                       headerBottom: headerBottom,
                       sliverSpacing: spacing,
                       onSettings: { closeSheet(); nav.present(.tripSettings) })
            .offset(y: isOpen ? 0 : size.height)
            .allowsHitTesting(isOpen)
            .animation(Layout.present, value: isOpen)
    }

    private var addButton: some View {
        ZStack {
            Circle().fill(Palette.textDefault)
            Image("icon-plus-fab").renderingMode(.template).foregroundStyle(.white)
        }
            .frame(width: Layout.addButton, height: Layout.addButton)
            .contentShape(Circle())
            .onTapGesture { nav.adding ? closeSheet() : openSheet() }
    }

    private func openSheet() {
        nav.adding = true
        typing = true
    }

    private func closeSheet() {
        nav.adding = false
        typing = false
        nav.draft = ""
    }

    /// Any change of view dismisses the create sheet — leaving it open across a
    /// navigation would strand a half-typed draft on an unrelated screen.
    private func changeView(_ change: () -> Void) {
        closeSheet()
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
    let path: [Route]
    var onCrumb: (Int) -> Void
    var onAvatar: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            crumbs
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
    private var crumbs: some View {
        HStack(spacing: 4) {
            ForEach(Array(path.enumerated()), id: \.offset) { i, route in
                if i > 0 {
                    Text("/").foregroundStyle(Palette.textMuted)
                }
                Text(route.crumb)
                    .foregroundStyle(i == path.count - 1 ? Palette.textDefault
                                                         : Palette.textMuted)
                    // Only the current crumb may shorten; earlier ones are
                    // the way back and stay readable.
                    .fixedSize(horizontal: i < path.count - 1, vertical: false)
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
    var onSettings: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            Text(trip.place)
                .foregroundStyle(Palette.rowTitle)
                .offset(y: DesignY.capTop(120, 14))

            (Text(trip.span).foregroundStyle(Palette.rowTitle)
             + Text("   12 days").foregroundStyle(Palette.metaDim))
                .offset(y: DesignY.capTop(138, 14))

            HStack(spacing: 12) {
                Image("icon-calendar").renderingMode(.template)
                Image("icon-share").renderingMode(.template)
                Image("icon-settings").renderingMode(.template)
                    .contentShape(Rectangle().inset(by: -12))
                    .onTapGesture(perform: onSettings)
            }
            .foregroundStyle(Palette.iconStroke)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .offset(y: DesignY.fromTop(126))             // icon row 126..142
        }
        .font(Typeface.display(14))
        .tracking(0.28)
        .padding(.horizontal, Layout.margin)
    }
}
