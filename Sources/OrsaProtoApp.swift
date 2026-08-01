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

    /// Custom is the decision — the system sheet can't do full-bleed, an
    /// undimmed page, even gutters, or the add button travelling onto it. The
    /// toggle stays in Settings so the comparison remains reproducible.
    var useSystemSheet = false
}

/// Owns the header so it is one persistent view across every screen — that's
/// what keeps "All trips" stationary while the rest of the breadcrumb fades in.
/// It also sits on the background layer, behind the cards, so cards can scroll
/// over it. The add button lives here too, so it can travel continuously
/// between the screen corner and the create sheet.
struct RootView: View {
    @State private var nav = Nav()
    @State private var keyboard = Keyboard()
    @FocusState private var typing: Bool

    /// UIHostingController translates the whole root upward when the keyboard
    /// appears, and `.ignoresSafeArea(.keyboard)` does not prevent it. Measured
    /// here so it can be cancelled out, leaving the header genuinely fixed.
    @State private var hostShift: CGFloat = 0

    var body: some View {
        let size = Screen.size
        let headerBottom = Screen.top + Layout.headerBar
        let open = nav.open
        let isOpen = open != nil
        let settings = nav.showingSettings
        let system = nav.useSystemSheet
        // The system sheet presents above everything and needs no layout of our
        // own, so only the custom path drives these.
        let adding = nav.adding && !system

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
            Color.white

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

            SettingsView(nav: nav, width: size.width,
                         screenH: size.height, headerBottom: headerBottom)
                .offset(x: settings ? 0 : size.width)
                .allowsHitTesting(settings)
                .animation(Layout.push, value: settings)

            if !system {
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
            }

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
        .sheet(isPresented: Binding(get: { nav.adding && system },
                                    set: { if !$0 { closeSheet() } })) {
            SystemAddSheet(placeholder: placeholder(isOpen),
                           keyboardHeight: keyboard.height,
                           text: $nav.draft,
                           onDismiss: closeSheet)
        }
    }

    private func placeholder(_ isOpen: Bool) -> String {
        isOpen ? "Add a segment" : "Add a trip"
    }

    private func trips(headerBottom: CGFloat, isOpen: Bool) -> some View {
        TripsList(headerBottom: headerBottom) { trip in changeView { nav.open = trip } }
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
        Circle()
            .fill(Color(red: 0.89, green: 0.36, blue: 0.32))
            .frame(width: Layout.addButton, height: Layout.addButton)
            .contentShape(Circle())
            .onTapGesture { nav.adding ? closeSheet() : openSheet() }
    }

    private func openSheet() {
        nav.adding = true
        // The system sheet focuses its own field on appear.
        if !nav.useSystemSheet { typing = true }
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

struct Header: View {
    let safeTop: CGFloat
    let trip: Trip?
    let showingSettings: Bool
    var onExitTrip: () -> Void
    var onExitSettings: () -> Void
    var onAvatar: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: safeTop)
            HStack(spacing: 8) {
                if showingSettings {
                    // Back arrow rather than a parent label: this is a change of
                    // view, not a layer within one.
                    Image(systemName: "arrow.left")
                        .font(.system(size: 15))
                        .foregroundStyle(.black.opacity(0.45))
                        .onTapGesture(perform: onExitSettings)
                    Text("/").foregroundStyle(.black.opacity(0.25))
                    Text("Settings & Account").fontWeight(.semibold)
                } else {
                    Text("All trips")
                        .fontWeight(trip == nil ? .semibold : .regular)
                        .foregroundStyle(trip == nil ? .black : .black.opacity(0.4))
                        .onTapGesture { if trip != nil { onExitTrip() } }

                    if let trip {
                        HStack(spacing: 8) {
                            Text("/").foregroundStyle(.black.opacity(0.25))
                            Text("\(trip.name) detail").fontWeight(.semibold)
                        }
                        .transition(.opacity)
                    }
                }

                Spacer()

                Circle().fill(.brown.opacity(0.6)).frame(width: 20, height: 20)
                    .contentShape(Circle())
                    .onTapGesture(perform: onAvatar)
            }
            .font(.system(size: 15))
            .padding(.horizontal, Layout.gutter)
            .frame(height: Layout.headerBar)
        }
        .background(Color.white)
    }
}
