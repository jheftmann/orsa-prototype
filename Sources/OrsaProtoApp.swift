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

/// Navigation state lives in a reference type. Writing to `@State` from an
/// escaping closure held by a child view proved unreliable here — the write
/// landed but never invalidated the view.
@Observable
final class Nav {
    var open: Trip?
    var showingSettings = false
    var adding = false
    var draft = ""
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
        let open = nav.open
        let isOpen = open != nil
        let settings = nav.showingSettings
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
            Palette.pageBG

            Header(safeTop: Screen.top,
                   trip: open,
                   showingSettings: settings,
                   onExitTrip: { changeView { nav.open = nil } },
                   onExitSettings: { changeView { nav.showingSettings = false } },
                   onAvatar: { changeView { nav.showingSettings = true } })
                .animation(Layout.push, value: settings)
                .animation(Layout.present, value: isOpen)

            // Content slides left as Settings pushes in over it.
            trips(headerBottom: headerBottom, isOpen: isOpen)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by Settings, which reads as them scaling
                // rather than physically leaving.
                .offset(x: settings ? -size.width : 0)
                .animation(Layout.push, value: settings)

            detail(open: open, size: size, headerBottom: headerBottom,
                   isOpen: isOpen, spacing: sliverSpacing)
                // Slides fully out of the viewport. A partial parallax leaves the
                // cards half-covered by Settings, which reads as them scaling
                // rather than physically leaving.
                .offset(x: settings ? -size.width : 0)
                .animation(Layout.push, value: settings)
                .animation(Layout.slide, value: sliverSpacing)

            SettingsView(width: size.width,
                         screenH: size.height, headerBottom: headerBottom)
                .offset(x: settings ? 0 : size.width)
                .allowsHitTesting(settings)
                .animation(Layout.push, value: settings)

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
                .opacity(settings ? 0 : 1)
                .allowsHitTesting(!settings)
                .animation(Layout.slide, value: buttonTop)
                .animation(Layout.push, value: settings)
            }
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

    private func trips(headerBottom: CGFloat, isOpen: Bool) -> some View {
        HomeView(headerBottom: headerBottom) { trip in changeView { nav.open = trip } }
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
                       sliverSpacing: spacing)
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
        change()
    }
}

/// `c/nav` — one persistent header across both screens. The title is a slot:
/// "Orsa" on home, the trip name on detail, with the back link fading in above
/// it. Positioned by the design's cap-tops rather than by stack spacing, since
/// Figma trims text boxes to cap height.
struct Header: View {
    let safeTop: CGFloat
    let trip: Trip?
    let showingSettings: Bool
    var onExitTrip: () -> Void
    var onExitSettings: () -> Void
    var onAvatar: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            if let label = backLabel {
                Text(label)
                    .font(Typeface.display(14))
                    .foregroundStyle(Palette.backLink)
                    .offset(y: DesignY.capTop(64, 14))
                    .onTapGesture { showingSettings ? onExitSettings() : onExitTrip() }
                    .transition(.opacity)
            }

            Text(title)
                .font(Typeface.display(28))
                .foregroundStyle(Palette.textDefault)
                // Home's wordmark sits 6pt higher than the detail title, which
                // has the back link above it.
                .offset(y: DesignY.capTop(trip == nil && !showingSettings ? 80 : 86, 28))

            trailing
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, Layout.margin)
        .frame(height: DesignY.fromTop(118))
        .background(Palette.pageBG)
    }

    @ViewBuilder private var trailing: some View {
        if trip == nil && !showingSettings {
            Image("avatar")
                .resizable().scaledToFill()
                .frame(width: 32, height: 32)
                .clipShape(Circle())
                .contentShape(Circle())
                .offset(y: DesignY.fromTop(74))          // avatar box 74..106
                .onTapGesture(perform: onAvatar)
                .transition(.opacity)
        } else if !showingSettings {
            Image("icon-settings")
                .renderingMode(.template)
                .foregroundStyle(Palette.iconStroke)
                .frame(width: 16, height: 16)
                .contentShape(Rectangle())
                .offset(y: DesignY.fromTop(77))          // gear box 77..93
                .onTapGesture(perform: onAvatar)
                .transition(.opacity)
        }
    }

    private var title: String {
        if showingSettings { return "Settings" }
        return trip?.name ?? "Orsa"
    }

    private var backLabel: String? {
        if showingSettings { return "\u{2190} Back" }
        return trip == nil ? nil : "\u{2190} All trips"
    }
}

/// `Frame 46` — location, span, and the calendar/share icons.
struct TripMeta: View {
    let trip: Trip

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
