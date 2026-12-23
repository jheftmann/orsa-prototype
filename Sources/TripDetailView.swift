import SwiftUI
import Observation
import MapKit

/// Same reason as `Nav` — writes from a child's escaping closure need a
/// reference type to reliably invalidate the view.
@Observable
final class Stack {
    var scrollOffset: CGFloat = 0
}

/// The sheet stack only. The nav and the trip meta block are owned by RootView
/// and sit behind these, so sheets scroll over them.
struct TripDetailView: View {
    let trip: Trip
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    let isArchived: Bool
    var onMeta: (SheetKind) -> Void

    @State private var stack = Stack()
    @Environment(Nav.self) private var nav

    /// Sheets start below the trip meta block, not at the header.
    private var stackTop: CGFloat { headerBottom + 66 }

    var body: some View {
        let safeBottom = Screen.bottom
        let expanded = nav.panel
        let scrollOffset = stack.scrollOffset
        let behind = Panel.allCases.filter { $0.rawValue < expanded.rawValue }
        let inFront = Panel.allCases.filter { $0.rawValue > expanded.rawValue }

        ZStack(alignment: .top) {
            // Fixed behind the sheets, so they scroll over it.
            TripMeta(trip: trip, isArchived: isArchived, onOpen: onMeta)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            // Listed explicitly rather than via ForEach: ForEach reused its
            // children and stopped re-invoking the builder, so the cards kept
            // stale positions when `expanded` changed.
            sheet(.notifications, expanded, behind, inFront, safeBottom, scrollOffset)
            sheet(.map, expanded, behind, inFront, safeBottom, scrollOffset)
            sheet(.itinerary, expanded, behind, inFront, safeBottom, scrollOffset)
        }
        // `.top` matters: without it the frame centres the stack vertically, and
        // since the cards' offsets don't contribute to layout height, the whole
        // stack drifts down by half the leftover space.
        .frame(width: width, height: screenH, alignment: .top)
    }

    private func sheet(_ panel: Panel,
                       _ expanded: Panel,
                       _ behind: [Panel],
                       _ inFront: [Panel],
                       _ safeBottom: CGFloat,
                       _ scrollOffset: CGFloat) -> some View {
        SheetCard(
            panel: panel,
            expanded: expanded,
            top: top(for: panel, behind: behind, inFront: inFront,
                     safeBottom: safeBottom, scrollOffset: scrollOffset),
            screenH: screenH,
            width: width,
            // Its size when open, always: a map that resizes re-frames itself.
            mapHeight: max(screenH - (stackTop + Layout.sliver) - Screen.bottom
                           - Layout.sliver + Layout.sheetCorner, 1),
            onScroll: {
                stack.scrollOffset = $0
                // Pulled past the top: bring back the days gone by.
                if panel == .itinerary, $0 < -Layout.pullForPast, !nav.showsPastDays {
                    withAnimation(Layout.slide) { nav.showsPastDays = true }
                }
            },
            onTap: {
                stack.scrollOffset = 0
                nav.panel = panel
            }
        )
    }

    private func top(for panel: Panel,
                     behind: [Panel],
                     inFront: [Panel],
                     safeBottom: CGFloat,
                     scrollOffset: CGFloat) -> CGFloat {
        if let i = behind.firstIndex(of: panel) {
            // Slides up as the expanded sheet scrolls, then clamps under the
            // header. The first one never moves — it's already at the top.
            return max(stackTop,
                       stackTop + CGFloat(i) * Layout.sliver - scrollOffset * Layout.sliverParallax)
        }
        if let j = inFront.firstIndex(of: panel) {
            // Docked to the bottom; never moves.
            return screenH - safeBottom - CGFloat(inFront.count - j) * Layout.sliver
        }
        return stackTop + CGFloat(behind.count) * Layout.sliver
    }
}

/// One sheet. Identical view structure whether expanded or collapsed — only
/// `top` changes — so switching animates as a slide instead of a swap.
private struct SheetCard: View {
    let panel: Panel
    let expanded: Panel
    let top: CGFloat
    let screenH: CGFloat
    let width: CGFloat
    let mapHeight: CGFloat
    var onScroll: (CGFloat) -> Void
    var onTap: () -> Void

    @Environment(Nav.self) private var nav
    @State private var position = ScrollPosition(edge: .top)

    private var isExpanded: Bool { panel == expanded }

    /// Clears the sheets docked over the foot of this one, and the add button.
    private var bottomRoom: CGFloat {
        let docked = Panel.allCases.count - 1 - panel.rawValue
        return max(Screen.bottom + CGFloat(docked) * Layout.sliver,
                   Layout.addInset + Layout.addButton) + Layout.gutter
    }

    /// Days gone by wait above the itinerary, so it has to give when pulled.
    private var pulls: Bool {
        panel == .itinerary && !nav.showsPastDays
            && nav.shownTrip?.itinerary.contains(where: \.isPast) == true
    }

    /// Notifications is green as a sliver over the itinerary (793:28216) and
    /// white once the map or itself is up (948:47638, 954:9981).
    private var fill: Color {
        panel == .notifications && expanded != .itinerary ? Palette.cardBG : panel.fill
    }

    var body: some View {
        ScrollView {
            body(for: panel)
                .padding(.bottom, bottomRoom)
                .frame(width: width, alignment: .topLeading)
                // No taller than the screen unless the content is, so a short
                // one has nowhere to scroll.
                .frame(minHeight: max(screenH - top, 1), alignment: .top)
                // Runs on past the end, so a bounce shows nothing underneath.
                .background(alignment: .top) {
                    UnevenRoundedRectangle(topLeadingRadius: Layout.sheetCorner,
                                           topTrailingRadius: Layout.sheetCorner)
                        .fill(fill)
                        .padding(.bottom, -Layout.overscroll)
                }
        }
        .scrollBounceBehavior(pulls ? .always : .basedOnSize)
        .scrollPosition($position)
        .scrollDisabled(!isExpanded || panel == .map)
        .scrollIndicators(.hidden)
        // The sheet keeps drawing past its frame, so it stays a solid layer all
        // the way down and can ride up over the header when scrolled.
        .scrollClipDisabled()
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, v in
            if isExpanded { onScroll(v) }
        }
        .frame(height: max(screenH - top, 1))
        .offset(y: top)
        // Keyed to `expanded`, not `top` — `top` also moves with scroll parallax,
        // which must not animate.
        .animation(Layout.slide, value: expanded)
        .onChange(of: isExpanded) { _, nowExpanded in
            if !nowExpanded { position.scrollTo(edge: .top) }
        }
        .onTapGesture { if !isExpanded { onTap() } }
    }

    @ViewBuilder private func body(for panel: Panel) -> some View {
        switch panel {
        case .notifications: NotificationSheet(isOverItinerary: expanded == .itinerary)
        case .map:
            // Down to where the itinerary docks, and under its round corners.
            MapSheet(width: width, height: mapHeight, isExpanded: isExpanded)
        case .itinerary: ItinerarySheet(isExpanded: isExpanded)
        }
    }
}

/// Alerts about the trip (948:47638), or "You're all set!" (954:9810).
private struct NotificationSheet: View {
    let isOverItinerary: Bool
    @Environment(Nav.self) private var nav

    var body: some View {
        let notices = nav.notices
        let alarm = isOverItinerary && !notices.isEmpty

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Circle().fill(alarm ? Palette.planning : Palette.added)
                    .frame(width: 6, height: 6)
                Text("Notifications")
                    .font(Typeface.meta(12))
                    .foregroundStyle(isOverItinerary ? Palette.notifLabel : Palette.added)
            }
            .padding(.horizontal, 12)
            .padding(.top, 14)

            VStack(spacing: 8) {
                ForEach(notices) { notice in
                    card(notice)
                }
                if notices.isEmpty {
                    Text("You’re all set!")
                        .font(Typeface.display(24))
                        .foregroundStyle(Palette.added)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.top, 24)
            // Only the label belongs on the sliver.
            .opacity(isOverItinerary ? 0 : 1)
        }
        .padding(.horizontal, Layout.margin)
        .animation(.easeOut(duration: 0.2), value: notices.count)
    }

    private func card(_ notice: Notice) -> some View {
        HStack(spacing: 18) {
            Image(systemName: notice.tone.icon)
                .font(.system(size: 14))
                .frame(width: 16)
            Text(notice.text)
                .font(Typeface.display(16))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .semibold))
                .frame(width: 16, height: 16)
                .contentShape(Rectangle().inset(by: -14))
                .onTapGesture { nav.dismiss(notice) }
        }
        .foregroundStyle(notice.tone.ink)
        .padding(.horizontal, 13)
        .frame(minHeight: 56)
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(notice.tone.ink, lineWidth: 1))
    }
}

/// A live map (954:9981). Zoomed far enough out it becomes the globe (954:10296).
private struct MapSheet: View {
    let width: CGFloat
    let height: CGFloat
    let isExpanded: Bool
    @Environment(Nav.self) private var nav

    @State private var camera = MapCameraPosition.automatic
    @State private var isFar = false

    var body: some View {
        Map(position: $camera) {
            ForEach(nav.pins) { pin in
                if let at = pin.at {
                    Marker(pin.title.replacingOccurrences(of: "Check in: ", with: "")
                                    .replacingOccurrences(of: "Check out: ", with: ""),
                           systemImage: symbol(pin.kind), coordinate: at)
                        .tint(pin.kind.ink)
                }
            }
        }
        // Keeps Apple's credit clear of the sheet that covers the foot.
        .safeAreaPadding(.bottom, Layout.sheetCorner + 6)
        .mapStyle(isFar ? .imagery(elevation: .realistic)
                        : .standard(elevation: .realistic))
        .onMapCameraChange { isFar = $0.camera.distance > 3_000_000 }
        .frame(width: width, height: height)
        .clipShape(UnevenRoundedRectangle(topLeadingRadius: Layout.sheetCorner,
                                          topTrailingRadius: Layout.sheetCorner))
        // Collapsed, a tap raises the sheet.
        .allowsHitTesting(isExpanded)
        .frame(maxWidth: .infinity, alignment: .top)
        // Re-aim for each trip; panning is left alone after that.
        .onChange(of: nav.openTrip?.id, initial: true) { _, open in
            if open != nil { camera = .region(region) }
        }
    }

    private func symbol(_ kind: Segment.Kind) -> String {
        switch kind {
        case .flight: "airplane"
        case .stay: "bed.double.fill"
        case .activity: "cup.and.saucer.fill"
        }
    }

    /// Frames the trip's pins. With none, home.
    private var region: MKCoordinateRegion {
        let spots = nav.pins.compactMap(\.at)
        let lats = spots.map(\.latitude), lons = spots.map(\.longitude)
        guard let south = lats.min(), let north = lats.max(),
              let west = lons.min(), let east = lons.max() else {
            return MKCoordinateRegion(
                center: CLLocationCoordinate2D(latitude: 34.05, longitude: -118.24),
                span: MKCoordinateSpan(latitudeDelta: 2, longitudeDelta: 2))
        }
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (south + north) / 2,
                                           longitude: (west + east) / 2),
            span: MKCoordinateSpan(latitudeDelta: max((north - south) * 1.6, 0.08),
                                   longitudeDelta: max((east - west) * 1.6, 0.08)))
    }
}

private struct ItinerarySheet: View {
    let isExpanded: Bool
    @Environment(Nav.self) private var nav

    var body: some View {
        VStack(spacing: 0) {
            // Collapsed, a tap anywhere on the sliver should raise the sheet.
            FilterBar()
                .allowsHitTesting(isExpanded)
            if nav.isOpenTripEmpty {
                ForwardingHint()
                    .padding(.horizontal, Layout.margin)
                    .padding(.top, 16)
                    .allowsHitTesting(isExpanded)
            }
            VStack(spacing: 2) {
                ForEach(nav.listedDays, id: \.day.id) { listed in
                    DayHeader(day: listed.day, isEmpty: listed.segments.isEmpty)
                    ForEach(listed.segments) { segment in
                        SegmentRow(segment: segment,
                                   faded: nav.isOpenTripOver || listed.day.isPast)
                            .contentShape(Rectangle())
                            .onTapGesture { nav.open(segment) }
                            // A collapsed sheet raises instead.
                            .allowsHitTesting(isExpanded)
                    }
                }
            }
            .padding(.horizontal, Layout.margin)
        }
    }
}

private struct FilterBar: View {
    @Environment(Nav.self) private var nav

    var body: some View {
        HStack(spacing: 4) {
            ForEach(FilterKind.allCases, id: \.self) { kind in
                DropChip(label: kind.rawValue.capitalized,
                         isOn: !(nav.filters[kind] ?? []).isEmpty) {
                    nav.present(.filter(kind))
                }
            }
            Spacer(minLength: 0)
            // Dates with nothing on them (776:24864).
            DropChip(label: nil, symbol: "eye", isOn: nav.showsEmptyDays,
                     offInk: Palette.hairline, dotted: false) {
                nav.showsEmptyDays.toggle()
            }
        }
        .padding(.horizontal, Layout.margin)
        .padding(.vertical, 16)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Palette.divider).frame(height: 1)
        }
    }
}

/// `c/date` — day number, weekday, and a right-aligned location.
private struct DayHeader: View {
    let day: Day
    let isEmpty: Bool

    /// Grey, fainter with nothing on it; today is black with a red number.
    private var ink: Color {
        day.isToday ? Palette.textDefault
            : day.isPast || isEmpty ? Palette.controlLine : Palette.metaInk
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(day.number)
                .foregroundStyle(day.isToday ? Palette.planning : ink)
                .frame(minWidth: 14, alignment: .center)
            Text(day.date)
            Spacer(minLength: 0)
            Text(day.place)
        }
        .font(Typeface.display(12))
        .foregroundStyle(ink)
        .padding(.horizontal, 12)
        .padding(.top, 24)
        .padding(.bottom, 8)
    }
}

/// `c/segments` — icon, title with optional code, optional subtitle, status dot.
///
/// Height is pinned rather than derived from the content. The design's text
/// boxes are trimmed to cap height, so letting the text frames drive the row
/// rendered it at 69pt on device against a spec of 54. See `CapText`.
struct SegmentRow: View {
    let segment: Segment
    /// On a trip that is over (853:4542).
    var faded = false

    /// 12 padding + text block + 12. With a subtitle the block is 14 (title
    /// cap) + 8 + 8 (subtitle cap) = 30, giving 54. Without one the icon's
    /// 16pt sets the floor instead of the 14pt title, giving 40.
    private var height: CGFloat { segment.subtitle == nil ? 40 : 54 }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(segment.kind.icon)
                .renderingMode(.template)
                .foregroundStyle(faded ? Palette.controlLine : segment.kind.ink)
                .frame(width: 18, height: 16)

            VStack(alignment: .leading, spacing: 8) {
                // A cap box's bottom edge is the baseline, so aligning bottoms
                // is what sits the flight code on the title's baseline.
                HStack(alignment: .bottom, spacing: 8) {
                    CapText(segment.title, .display, 20)
                        .foregroundStyle(faded ? Palette.hintInk : segment.titleInk)
                    if let code = segment.code {
                        CapText(code, .meta, 12)
                            .foregroundStyle(Palette.code)
                    }
                }
                if let subtitle = segment.subtitle {
                    CapText(subtitle, .meta, 12)
                        .foregroundStyle(segment.kind == .stay ? Palette.rowSubHotel
                                                               : Palette.textMuted)
                }
            }

            Spacer(minLength: 0)

            Circle().fill(faded ? Palette.controlLine : segment.dot).frame(width: 6, height: 6)
                .frame(maxHeight: .infinity, alignment: .center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: height, alignment: .top)
        .background {
            let shape = RoundedRectangle(cornerRadius: Layout.tileRadius)
            if faded { shape.strokeBorder(Palette.hairline, lineWidth: 1) }
            else { shape.fill(Palette.cardBG) }
        }
    }
}
