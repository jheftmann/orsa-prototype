import SwiftUI

/// Everything that dims the page: bottom sheets, in one system. `Nav.sheets` is the stack; the last one is on top.
///
/// Each layer is mounted explicitly and parked off-screen (see the note in
/// OrsaProtoApp on why nothing here switches inside a single slot). Declaration
/// order is the stacking order.
struct SheetHost: View {
    let nav: Nav
    let size: CGSize
    let keyboard: Keyboard
    /// Scrolling sheets rest just under the header.
    let headerBottom: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            bottomSheet(.filter(.type)) { filter(.type) }
            bottomSheet(.filter(.status)) { filter(.status) }
            bottomSheet(.filter(.traveler)) { filter(.traveler) }
            bottomSheet(.sort) { sortSheet }
            bottomSheet(.search) {
                SearchContent(nav: nav, isUp: nav.sheets.contains(.search), keyboard: keyboard)
            }
            bottomSheet(.tripSettings) {
                TripSettings(name: nav.openTrip?.name ?? "",
                             isArchived: nav.archived.contains(nav.openTrip?.id ?? UUID()),
                             isUp: nav.sheets.contains(.tripSettings),
                             keyboard: keyboard,
                             onRename: nav.rename,
                             onClose: nav.dismissSheet,
                             onArchive: nav.archiveOpenTrip,
                             onUnarchive: nav.unarchiveOpenTrip,
                             onDelete: { nav.askToDelete(.trip) })
            }
            bottomSheet(.share, pages: [
                page(.collaborate, of: .share) { collaborate(isUp: $0) },
                page(.shareItinerary, of: .share) { _ in
                    ShareItineraryContent(link: "https://orsa.world/shared/d9a0f3a1f8bb",
                                          onClose: nav.closeSheet)
                },
            ]) {
                ShareContent(onCollaborate: { nav.present(.collaborate) },
                             onItinerary: { nav.present(.shareItinerary) },
                             onClose: nav.closeSheet)
            }
            bottomSheet(.calendar) {
                CalendarContent(link: "https://orsa.world/api/calendar/6a2f",
                                onClose: nav.dismissSheet)
            }
            bottomSheet(.add) { add(isUp: !nav.pages(.add).isEmpty) }
            bottomSheet(.booking, bare: true, pages: [
                page(.assign, of: .booking) { assign(isUp: $0) },
                page(.add, of: .booking) { add(isUp: $0) },
            ]) {
                BookingContent(nav: nav, restTop: headerBottom, size: size,
                               keyboard: keyboard)
            }
            bottomSheet(.bookingEmail, bare: true) {
                BookingEmailContent(booking: nav.booking, restTop: headerBottom, size: size,
                                    keyboard: keyboard, onClose: nav.dismissSheet)
            }
            bottomSheet(.assign, pages: [page(.add, of: .assign) { add(isUp: $0) }]) {
                assign(isUp: !nav.pages(.assign).isEmpty)
            }
            bottomSheet(.confirmDelete) {
                ConfirmContent(what: nav.deleting,
                               onCancel: nav.dismissSheet,
                               onConfirm: nav.confirmDeletion)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .allowsHitTesting(!nav.sheets.isEmpty)
    }

    private func collaborate(isUp: Bool) -> some View {
        CollaborateContent(link: "https://orsa.world/join/6a2f",
                           people: nav.openCollaborators,
                           isUp: isUp,
                           keyboard: keyboard,
                           onChange: nav.setCollaborators,
                           onClose: nav.closeSheet)
    }

    private func add(isUp: Bool) -> some View {
        AddContent(inTrip: nav.openTrip != nil && nav.holding == nil,
                   isUp: isUp,
                   keyboard: keyboard,
                   onCreate: nav.create(from:),
                   onClose: nav.closeSheet)
    }

    private func assign(isUp: Bool) -> some View {
        AssignContent(trips: nav.trips,
                      current: nav.assigning?.trip,
                      isUp: isUp,
                      onAssign: nav.assign(to:),
                      onCreate: nav.createTripForAssigning,
                      onClose: nav.closeSheet)
    }

    private func page<V: View>(_ kind: SheetKind, of root: SheetKind,
                               content: (Bool) -> V) -> SheetPage {
        SheetPage(kind: kind, view: AnyView(content(nav.pages(root).contains(kind))))
    }

    private func filter(_ kind: FilterKind) -> some View {
        ChoiceSheet(title: Text("Filter by ").foregroundColor(Palette.controlLine)
                        + Text(kind.rawValue).foregroundColor(Palette.textDefault),
                    options: kind.options,
                    // A booking is one or the other, so these are radio buttons.
                    single: kind == .status,
                    applied: nav.activeFilters[kind] ?? [],
                    isUp: nav.sheets.contains(.filter(kind)),
                    onApply: { nav.apply(kind, $0) },
                    onClose: nav.dismissSheet)
    }

    /// Not drawn: the filter sheet's pattern with the web app's sort options,
    /// one at a time.
    private var sortSheet: some View {
        ChoiceSheet(title: Text("Sort by").foregroundColor(Palette.textDefault),
                    options: BookingSort.allCases.map(\.rawValue),
                    single: true,
                    resting: [BookingSort.newest.rawValue],
                    applied: [nav.sort.rawValue],
                    isUp: nav.sheets.contains(.sort),
                    onApply: { nav.apply($0.first.flatMap(BookingSort.init) ?? .newest) },
                    onClose: nav.dismissSheet)
    }

    private func bottomSheet<Content: View>(_ kind: SheetKind,
                                            bare: Bool = false,
                                            pages: [SheetPage] = [],
                                            @ViewBuilder content: () -> Content) -> some View {
        BottomSheet(isUp: nav.isShowing(kind),
                    isCovered: nav.isCovered(kind),
                    size: size,
                    restTop: bare ? headerBottom : nil,
                    open: nav.pages(kind),
                    pages: pages,
                    onDismiss: nav.closeSheet,
                    onBack: nav.dismissSheet,
                    content: content())
    }

}

/// A page a chevron row opens inside its sheet.
private struct SheetPage {
    let kind: SheetKind
    let view: AnyView
}

extension EnvironmentValues {
    /// Set on pages opened from a sheet: their header offers the way back.
    @Entry var sheetBack: (() -> Void)? = nil
}

/// 20% black. Stacked layers each bring their own, so the page gets darker
/// with each one, as drawn.
private struct Scrim: View {
    let isUp: Bool
    var onTap: () -> Void

    var body: some View {
        Color.black
            .opacity(isUp ? 0.2 : 0)
            .animation(.easeOut(duration: 0.25), value: isUp)
            .onTapGesture(perform: onTap)
    }
}

/// The top edge of a scrolling sheet, for the sheet that carries it.
struct SheetTopKey: PreferenceKey {
    static let defaultValue: CGFloat? = nil
    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = value ?? nextValue()
    }
}

/// Animates how far the sheet has risen, not where it is, so the distance can
/// be measured as it opens and still be the one used.
private struct Rise: ViewModifier, Animatable {
    var progress: CGFloat
    let distance: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func body(content: Content) -> some View {
        content.offset(y: (1 - progress) * distance)
    }
}

private struct BottomSheet<Content: View>: View {
    let isUp: Bool
    /// Another layer is above this one.
    let isCovered: Bool
    let size: CGSize
    /// Where a tall sheet rests. Its content draws its own surface and handles
    /// its own scrolling; nil is a sheet that hugs its content.
    let restTop: CGFloat?
    /// This sheet's part of the stack: itself, then whatever was opened from it.
    let open: [SheetKind]
    let pages: [SheetPage]
    var onDismiss: () -> Void
    var onBack: () -> Void
    let content: Content

    @GestureState private var drag: CGFloat = 0
    /// Follows `open`, but holds still while the sheet drops away.
    @State private var shown: [SheetKind] = []
    @State private var rootHeight: CGFloat?
    @State private var heights: [SheetKind: CGFloat] = [:]
    /// Where a tall sheet's top has been scrolled to.
    @State private var tallTop: CGFloat?

    private var isDeep: Bool { shown.count > 1 }
    private var isTall: Bool { restTop != nil && !isDeep }
    /// The height of whatever page is showing.
    private var height: CGFloat? {
        if isDeep, let top = shown.last { return heights[top] }
        return restTop.map { size.height - $0 } ?? rootHeight
    }

    /// How far down the sheet parks: just its own height, and a touch more so
    /// the bounce on closing doesn't peek back.
    private var travel: CGFloat {
        let own = isTall ? size.height - (tallTop ?? restTop ?? 0) : height ?? size.height
        return own + 12
    }

    private var surface: some View {
        ZStack(alignment: .bottom) {
            root
                .offset(x: isDeep ? -size.width : 0)

            ForEach(pages, id: \.kind) { page in
                hugging(page.view) { heights[page.kind] = $0 }
                    .environment(\.sheetBack, onBack)
                    .offset(x: page.kind == shown.last ? 0
                                : shown.contains(page.kind) ? -size.width : size.width)
            }
        }
        .frame(width: size.width, height: size.height, alignment: .bottom)
        .background(alignment: .bottom) {
            Palette.cardBG
                .frame(height: (height ?? 0) + Layout.bounceRoom)
                .offset(y: Layout.bounceRoom)
                .opacity(isTall ? 0 : 1)
        }
        .mask(alignment: .bottom) {
            UnevenRoundedRectangle(topLeadingRadius: Layout.sheetCorner,
                                   topTrailingRadius: Layout.sheetCorner)
                .frame(height: (isTall ? size.height : height ?? size.height) + Layout.bounceRoom)
                .offset(y: Layout.bounceRoom)
        }
        .animation(Layout.slide, value: rootHeight)
        .animation(Layout.slide, value: heights)
    }

    @ViewBuilder private var root: some View {
        if restTop != nil {
            content
        } else {
            hugging(content) { rootHeight = $0 }
        }
    }

    /// Pinned to the top edge of the surface, so it rides up and down with it.
    private func hugging(_ content: some View,
                         measured: @escaping (CGFloat) -> Void) -> some View {
        content
            .padding(.top, 24)
            .padding(.horizontal, Layout.margin)
            .frame(width: size.width, alignment: .top)
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { measured($0) }
            .frame(height: height, alignment: .top)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Scrim(isUp: isUp, onTap: onDismiss)

            surface
                // Content swapped in as the sheet opens rides up with it
                // instead of appearing where it will end up.
                .geometryGroup()
                .offset(y: drag)
                .modifier(Rise(progress: isUp ? 1 : 0, distance: travel))
                .animation(Layout.slide, value: isUp)
                .animation(Layout.quick, value: drag)
                .gesture(
                    DragGesture(coordinateSpace: .global)
                        .updating($drag) { v, state, _ in state = max(v.translation.height, 0) }
                        .onEnded { v in
                            if v.translation.height > 80 {
                                onDismiss()
                            } else if isDeep, v.translation.width > 80 {
                                onBack()
                            }
                        }
                )
        }
        .onPreferenceChange(SheetTopKey.self) { tallTop = $0 }
        .blur(radius: isCovered ? Layout.scrimBlur : 0)
        .animation(.easeOut(duration: 0.25), value: isCovered)
        .allowsHitTesting(isUp && !isCovered)
        .onChange(of: open, initial: true) { old, new in
            guard !new.isEmpty else { return }
            // Sideways only while it is already up.
            if old.isEmpty { shown = new } else { withAnimation(Layout.push) { shown = new } }
        }
    }
}

// MARK: - Contents

struct SheetHeader: View {
    let title: Text
    var wraps = false
    var onClose: () -> Void

    @Environment(\.sheetBack) private var back

    var body: some View {
        HStack(alignment: wraps ? .top : .center) {
            if let back {
                RowControl(symbol: "chevron.left", ink: Palette.controlLine,
                           line: Palette.controlLine)
                    .contentShape(Rectangle().inset(by: -10))
                    .onTapGesture(perform: back)
            }
            title.font(Typeface.display(24))
                .fixedSize(horizontal: false, vertical: wraps)
            Spacer(minLength: 0)
            RowControl(symbol: "xmark", ink: Palette.controlLine, line: Palette.controlLine)
                .contentShape(Rectangle().inset(by: -10))
                .onTapGesture(perform: onClose)
        }
        .frame(height: wraps ? nil : 24)
    }
}

/// `c/ui control` — a 24pt ringed glyph.
private struct RowControl: View {
    let symbol: String
    let ink: Color
    let line: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 10, weight: .semibold))
            .foregroundStyle(ink)
            .frame(width: 24, height: 24)
            .overlay(Circle().strokeBorder(line, lineWidth: 1))
    }
}

/// `c/list row` — control, label, hairline under all but the last.
struct ListRow: View {
    let symbol: String
    let label: String
    let ink: Color
    var isLast = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                RowControl(symbol: symbol, ink: ink, line: ink)
                Text(label)
                    .font(Typeface.display(24))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .frame(height: 56)
            if !isLast {
                Rectangle().fill(Palette.hairline).frame(height: 1)
            }
        }
        .contentShape(Rectangle())
    }
}

private struct PillButton: View {
    enum Style { case quiet, active, filled, destructive }
    let label: String
    let style: Style
    var action: () -> Void

    var body: some View {
        Text(label)
            .font(Typeface.display(16))
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(style == .filled ? Palette.textDefault : .clear, in: Capsule())
            .overlay(Capsule().strokeBorder(line, lineWidth: 1))
            .contentShape(Capsule())
            .onTapGesture(perform: action)
    }

    private var ink: Color {
        switch style {
        case .quiet: Palette.controlLine
        case .active: Palette.textDefault
        case .filled: Palette.cardBG
        case .destructive: Palette.destructive
        }
    }

    private var line: Color {
        switch style {
        case .quiet: Palette.hairline
        case .active, .filled: Palette.textDefault
        case .destructive: Palette.destructive.opacity(0.2)
        }
    }
}

private struct ChoiceSheet: View {
    let title: Text
    let options: [String]
    var single = false
    /// What Reset goes back to.
    var resting: Set<String> = []
    let applied: Set<String>
    let isUp: Bool
    var onApply: (Set<String>) -> Void
    var onClose: () -> Void

    /// Nothing changes on the page until Apply.
    @State private var draft: Set<String> = []

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: title, onClose: onClose)
                .padding(.bottom, 16)

            ForEach(Array(options.enumerated()), id: \.element) { i, option in
                let on = draft.contains(option)
                ListRow(symbol: on ? "xmark" : "plus",
                        label: option,
                        ink: on ? Palette.textDefault : Palette.controlLine,
                        isLast: i == options.count - 1)
                    .onTapGesture {
                        if single { draft = [option] }
                        else if on { draft.remove(option) }
                        else { draft.insert(option) }
                    }
            }

            HStack(spacing: 8) {
                PillButton(label: "Reset", style: draft == resting ? .quiet : .active) {
                    draft = resting
                }
                PillButton(label: "Apply", style: draft == applied ? .quiet : .active) {
                    onApply(draft)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 36)
        }
        .onChange(of: isUp) { _, up in
            if up { draft = applied }
        }
    }
}

/// "Search bookings" (900:12626). The list behind narrows as you type.
private struct SearchContent: View {
    @Bindable var nav: Nav
    let isUp: Bool
    let keyboard: Keyboard

    @FocusState private var typing: Bool

    var body: some View {
        HStack(spacing: 8) {
            TextField("", text: $nav.search,
                      prompt: Text("Search bookings").foregroundColor(Palette.controlLine))
                .font(Typeface.display(24))
                .foregroundStyle(Palette.textDefault)
                .tint(Palette.textDefault)
                .focused($typing)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .onSubmit { nav.dismissSheet() }
            // Closing with the cross clears; return or a tap outside keeps it.
            RowControl(symbol: "xmark", ink: Palette.controlLine, line: Palette.controlLine)
                .contentShape(Rectangle().inset(by: -10))
                .onTapGesture {
                    nav.search = ""
                    nav.dismissSheet()
                }
        }
        .padding(.bottom, keyboard.height > 0 ? keyboard.height + 24 : 36)
        .animation(.easeOut(duration: keyboard.duration), value: keyboard.height)
        .onChange(of: isUp) { _, up in typing = up }
    }
}

/// "Add this booking to a trip" (853:7188). One trip at a time.
private struct AssignContent: View {
    let trips: [Trip]
    let current: UUID?
    let isUp: Bool
    var onAssign: (UUID) -> Void
    var onCreate: () -> Void
    var onClose: () -> Void

    @State private var picked: UUID?

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: Text("Add this booking to a trip")
                            .foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 16)

            ForEach(trips) { trip in
                let on = picked == trip.id
                ListRow(symbol: on ? "xmark" : "plus",
                        label: trip.name,
                        ink: on ? Palette.textDefault : Palette.controlLine)
                    .onTapGesture { picked = trip.id }
            }
            ListRow(symbol: "chevron.right", label: "Create a new trip",
                    ink: Palette.controlLine, isLast: true)
                .onTapGesture(perform: onCreate)

            let ready = picked != nil && picked != current
            PillButton(label: "Add this booking", style: ready ? .active : .quiet) {
                if let picked, ready { onAssign(picked) }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 36)
        }
        .onChange(of: isUp) { _, up in
            if up { picked = current }
        }
    }
}

/// 861:10165; renaming 976:34200; archived 976:36143.
private struct TripSettings: View {
    let name: String
    let isArchived: Bool
    let isUp: Bool
    let keyboard: Keyboard
    var onRename: (String) -> Void
    var onClose: () -> Void
    var onArchive: () -> Void
    var onUnarchive: () -> Void
    var onDelete: () -> Void

    @State private var renaming = false
    @State private var draft = ""
    @FocusState private var typing: Bool

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: Text("Trip settings").foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 32)

            if renaming {
                nameField
            } else {
                ListRow(symbol: "pencil", label: name,
                        ink: isArchived ? Palette.controlLine : Palette.textDefault)
                    .onTapGesture {
                        draft = name
                        renaming = true
                        typing = true
                    }
            }
            if isArchived {
                ListRow(symbol: "xmark", label: "Unarchive", ink: Palette.textDefault)
                    .onTapGesture(perform: onUnarchive)
            } else {
                // Grey as drawn (861:10165), though it is tappable.
                ListRow(symbol: "xmark", label: "Archive", ink: Palette.controlLine)
                    .onTapGesture(perform: onArchive)
            }
            ListRow(symbol: "xmark", label: "Delete",
                    ink: isArchived ? Palette.controlLine : Palette.destructive, isLast: true)
                .onTapGesture(perform: onDelete)
        }
        .padding(.bottom, renaming && keyboard.height > 0 ? keyboard.height + 16 : 24)
        .animation(.easeOut(duration: keyboard.duration), value: keyboard.height)
        // Closing the sheet any way keeps what was typed.
        .onChange(of: isUp) { _, up in
            if !up, renaming { commit() }
        }
    }

    private var nameField: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                RowControl(symbol: "pencil", ink: Palette.controlLine, line: Palette.controlLine)
                TextField("", text: $draft,
                          prompt: Text(name).foregroundColor(Palette.controlLine))
                    .font(Typeface.display(24))
                    .foregroundStyle(Palette.textDefault)
                    .tint(Palette.textDefault)
                    .focused($typing)
                    .submitLabel(.done)
                    .onSubmit(commit)
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Palette.controlLine)
                    .contentShape(Rectangle().inset(by: -14))
                    .onTapGesture { draft = "" }
            }
            .frame(height: 56)
            Rectangle().fill(Palette.hairline).frame(height: 1)
        }
        // The field is built after the tap, so focus it once it exists.
        .onAppear { typing = true }
    }

    private func commit() {
        onRename(draft)
        renaming = false
        typing = false
    }
}

/// "Share this trip" (861:9556).
private struct ShareContent: View {
    var onCollaborate: () -> Void
    var onItinerary: () -> Void
    var onClose: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            SheetHeader(title: Text("Share this trip").foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 16)
            ListRow(symbol: "chevron.right", label: "Add a collaborator", ink: Palette.metaInk)
                .onTapGesture(perform: onCollaborate)
            ListRow(symbol: "chevron.right", label: "Share itinerary",
                    ink: Palette.metaInk, isLast: true)
                .onTapGesture(perform: onItinerary)
        }
        .padding(.bottom, 24)
    }
}

/// "Share itinerary" (976:29004): a link anyone can read.
private struct ShareItineraryContent: View {
    let link: String
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(title: Text("Share itinerary").foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 16)
            Text("Anyone with this link can view the trip — no account needed.")
                .font(Typeface.display(12))
                .foregroundStyle(Palette.metaInk)
            CopyField(text: link)
                .padding(.top, 24)
        }
        .padding(.bottom, 36)
    }
}

/// "Add a collaborator" (976:28832).
private struct CollaborateContent: View {
    let link: String
    let people: [String]
    let isUp: Bool
    let keyboard: Keyboard
    var onChange: ([String]) -> Void
    var onClose: () -> Void

    @State private var email = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(title: Text("Add a collaborator")
                            .foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 16)
            hint("Invite someone to join this trip. They'll need an account.")

            hint("Send a link to someone to invite them to join this trip.")
                .padding(.top, 40)
            CopyField(text: link).padding(.top, 8)

            hint("Invite them by email").padding(.top, 24)
            InputField(prompt: "email address", text: $email, symbol: "arrow.right.circle") {
                let address = email.trimmingCharacters(in: .whitespaces)
                if address.contains("@"), !people.contains(address) {
                    onChange(people + [address])
                    email = ""
                }
            }
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .padding(.top, 8)

            if !people.isEmpty {
                hint("Here’s who’s coming on this trip").padding(.top, 24)
                ForEach(people, id: \.self) { person in
                    ListRow(symbol: "xmark", label: person, ink: Palette.controlLine,
                            isLast: person == people.last)
                        .onTapGesture { onChange(people.filter { $0 != person }) }
                }
            }
        }
        .padding(.bottom, keyboard.height > 0 ? keyboard.height + 16 : 36)
        .animation(.easeOut(duration: keyboard.duration), value: keyboard.height)
        .onChange(of: isUp) { _, up in
            if !up { email = "" }
        }
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(Typeface.display(12))
            .foregroundStyle(Palette.metaInk)
    }
}

/// "Add this trip to your calendar" (861:9718).
private struct CalendarContent: View {
    let link: String
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(title: Text("Add this trip to your calendar")
                            .foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 16)
            HStack(spacing: 4) {
                Text("Add this itinerary to your Google or Apple calendar.")
                    .font(Typeface.display(12))
                    .foregroundStyle(Palette.metaInk)
                // What it opens isn't drawn, so it does nothing yet.
                Image(systemName: "questionmark.circle")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.controlLine)
            }
            CopyField(text: link)
                .padding(.top, 24)
        }
        .padding(.bottom, 36)
    }
}

/// "Add to this trip" inside a trip, "Start planning a new trip" elsewhere.
/// Rides on the keyboard: the surface runs on behind it so no seam can open.
private struct AddContent: View {
    let inTrip: Bool
    let isUp: Bool
    let keyboard: Keyboard
    var onCreate: (String) -> Void
    var onClose: () -> Void

    @State private var text = ""
    /// The sentence has been read: its joining words step back (901:25759).
    @State private var read = false
    @FocusState private var typing: Bool
    /// Where the form is on screen, and whether it has come to rest there. The
    /// examples wait for that: on a first opening the keyboard can hold up the
    /// whole slide, so no fixed delay is safe.
    @State private var place = CGPoint.zero
    @State private var landed = false

    // From the CMS in the real app: orsa-docs, technical/cms-content.md.
    private static let tripExamples = [
        "I want to go to Japan in April and see the cherry blossoms",
        "A week in Oaxaca for Día de Muertos",
        "A long weekend in New York for a friend’s wedding",
    ]
    private static let bookingExamples = [
        "Dinner at The Odeon on Tuesday",
        "Flight to Tokyo on April 3 at 11am",
        "Three nights at the Ace Hotel from Friday",
    ]

    /// Stands in for the server: the words that only join the parts.
    private static let joiners: Set<String> = ["at", "on", "in", "from", "to", "with", "for"]

    /// The sentence with its joining words greyed, or nil if it has none.
    private var marked: AttributedString? {
        var out = AttributedString()
        var found = false
        for (i, word) in text.split(separator: " ", omittingEmptySubsequences: false).enumerated() {
            if i > 0 { out += AttributedString(" ") }
            var part = AttributedString(String(word))
            let joins = i > 0 && Self.joiners.contains(word.lowercased())
            part.foregroundColor = joins ? Palette.controlLine : Palette.textDefault
            found = found || joins
            out += part
        }
        return found ? out : nil
    }

    var body: some View {
        // Only inside a trip is the sentence drawn being read.
        let marks = inTrip && read ? marked : nil

        VStack(alignment: .leading, spacing: 0) {
            SheetHeader(title: Text(inTrip ? "Add to this trip" : "Start planning a new trip")
                            .foregroundColor(Palette.textDefault),
                        onClose: onClose)
                .padding(.bottom, 24)

            TextField("", text: $text, axis: .vertical)
                .font(Typeface.display(24))
                .foregroundStyle(marks == nil ? Palette.textDefault : .clear)
                .tint(Palette.textDefault)
                .focused($typing)
                // The field can't colour single words, and cuts a long hint off
                // at one line, so both are drawn over it.
                .overlay(alignment: .topLeading) {
                    Group {
                        if let marks {
                            Text(marks)
                        } else if text.isEmpty {
                            ExampleHint(examples: inTrip ? Self.bookingExamples : Self.tripExamples,
                                        running: isUp && landed)
                        }
                    }
                    .font(Typeface.display(24))
                    .fixedSize(horizontal: false, vertical: true)
                    .allowsHitTesting(false)
                }
                .frame(height: 170, alignment: .top)
                .contentShape(Rectangle())
                .onTapGesture { typing = true }

            Text("Reminder")
                .font(Typeface.display(12))
                .foregroundStyle(Palette.metaInk)
            Text("Forward bookings to {vanity url}")
                .font(Typeface.display(12))
                .foregroundStyle(Palette.controlLine)
                .padding(.top, 4)
                .padding(.bottom, 16)

            PillButton(label: "Create",
                       style: text.isEmpty ? .quiet : marks == nil ? .active : .filled) {
                if !text.isEmpty { onCreate(text) }
            }
            .padding(.bottom, keyboard.height > 0 ? keyboard.height + 24 : 36)
            .animation(.easeOut(duration: keyboard.duration), value: keyboard.height)
        }
        .onGeometryChange(for: CGPoint.self) {
            let origin = $0.frame(in: .global).origin
            return CGPoint(x: origin.x.rounded(), y: origin.y.rounded())
        } action: { place = $0 }
        .task(id: place) {
            try? await Task.sleep(for: Layout.sheetStill)
            // Still, and on screen rather than parked below or beside it.
            if !Task.isCancelled, isUp, place.y < Screen.size.height,
               place.x >= 0, place.x < Screen.size.width {
                landed = true
            }
        }
        // Read once the typing pauses.
        .task(id: text) {
            read = false
            try? await Task.sleep(for: .seconds(0.7))
            if !Task.isCancelled { read = true }
        }
        .onChange(of: isUp) { _, up in
            typing = up
            if up { text = "" } else { landed = false }
        }
    }
}

/// The empty field's example sentence: typed out, held, cleared at once, then the next,
/// while the sheet is up.
private struct ExampleHint: View {
    let examples: [String]
    let running: Bool

    @State private var index = 0
    @State private var typed = 0

    var body: some View {
        Text(shown)
            .accessibilityLabel(examples[index % examples.count])
            .task(id: running) {
                guard running else { return }
                // Each opening starts from the first.
                index = 0
                typed = 0
                do {
                    while true {
                        let length = examples[index % examples.count].count
                        while typed < length {
                            typed += 1
                            try await Task.sleep(for: Layout.typeStep)
                        }
                        try await Task.sleep(for: Layout.exampleDwell)
                        typed = 0
                        index += 1
                        try await Task.sleep(for: Layout.exampleGap)
                    }
                } catch {}
            }
    }

    /// The whole sentence, with what isn't typed yet left clear, so no word
    /// jumps to the next line halfway through.
    private var shown: AttributedString {
        let sentence = examples[index % examples.count]
        var done = AttributedString(sentence.prefix(typed))
        done.foregroundColor = Palette.controlLine
        var rest = AttributedString(sentence.dropFirst(typed))
        rest.foregroundColor = .clear
        return done + rest
    }
}

/// Delete confirmation (975:25070), for trips and bookings alike.
private struct ConfirmContent: View {
    let what: Deletion
    var onCancel: () -> Void
    var onConfirm: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SheetHeader(title: Text("Are you sure you want to delete this \(what == .trip ? "trip" : "booking")?")
                            .foregroundColor(Palette.textDefault),
                        wraps: true, onClose: onCancel)
            Text("This can’t be undone.")
                .font(Typeface.display(16))
                .foregroundStyle(Palette.controlLine)
            HStack(spacing: 8) {
                PillButton(label: "Cancel", style: .quiet, action: onCancel)
                PillButton(label: "Delete", style: .destructive, action: onConfirm)
            }
            .padding(.horizontal, 20)
        }
        .padding(.bottom, 36)
    }
}
