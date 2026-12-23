import SwiftUI
import Observation

/// Same reason as `Nav` — writes from a child's escaping closure need a
/// reference type to reliably invalidate the view.
@Observable
final class Stack {
    var expanded: Panel = .itinerary
    var scrollOffset: CGFloat = 0
}

/// The sheet stack only. The nav and the trip meta block are owned by RootView
/// and sit behind these, so sheets scroll over them.
struct TripDetailView: View {
    let trip: Trip
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    var onSettings: () -> Void

    @State private var stack = Stack()

    /// Sheets start below the trip meta block, not at the header.
    private var stackTop: CGFloat { headerBottom + 66 }

    var body: some View {
        let safeBottom = Screen.bottom
        let expanded = stack.expanded
        let scrollOffset = stack.scrollOffset
        let behind = Panel.allCases.filter { $0.rawValue < expanded.rawValue }
        let inFront = Panel.allCases.filter { $0.rawValue > expanded.rawValue }

        ZStack(alignment: .top) {
            // Fixed behind the sheets, so they scroll over it.
            TripMeta(trip: trip, onSettings: onSettings)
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
            onScroll: { stack.scrollOffset = $0 },
            onTap: {
                stack.scrollOffset = 0
                stack.expanded = panel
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
    var onScroll: (CGFloat) -> Void
    var onTap: () -> Void

    @State private var position = ScrollPosition(edge: .top)

    private var isExpanded: Bool { panel == expanded }

    var body: some View {
        ScrollView {
            body(for: panel)
                .frame(width: width, alignment: .topLeading)
                .frame(minHeight: screenH + Layout.overscroll, alignment: .top)
                .background(panel.fill, in: UnevenRoundedRectangle(
                    topLeadingRadius: Layout.sheetCorner,
                    topTrailingRadius: Layout.sheetCorner))
        }
        .scrollPosition($position)
        .scrollDisabled(!isExpanded)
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
        case .notifications: NotificationSheet()
        case .map: MapSheet(width: width)
        case .itinerary: ItinerarySheet(isExpanded: isExpanded)
        }
    }
}

/// Only the 36pt sliver is designed; the rest of the panel is empty.
private struct NotificationSheet: View {
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(Palette.planning).frame(width: 6, height: 6)
            Text("Notifications")
                .font(Typeface.meta(12))
                .foregroundStyle(Palette.notifLabel)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 28)
        .padding(.top, 14)
    }
}

/// Static export for now — a live MapKit view goes here later, which is why
/// it's isolated to this one view.
private struct MapSheet: View {
    let width: CGFloat

    var body: some View {
        Image("map")
            .resizable()
            .scaledToFill()
            .frame(width: width, height: 652)
            .clipped()
            .frame(maxWidth: .infinity, alignment: .top)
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
            VStack(spacing: 2) {
                ForEach(Mock.days) { day in
                    let segments = nav.segments(on: day).filter(nav.shows)
                    if !segments.isEmpty {
                        DayHeader(day: day)
                        ForEach(segments) { segment in
                            SegmentRow(segment: segment)
                                .contentShape(Rectangle())
                                .onTapGesture { nav.open(segment) }
                                // A collapsed sheet raises instead.
                                .allowsHitTesting(isExpanded)
                        }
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
        HStack(spacing: 12) {
            ForEach(FilterKind.allCases, id: \.self) { kind in
                // Black once applied — the design doesn't draw this state.
                Pill(label: kind.rawValue.capitalized,
                     isOn: !(nav.filters[kind] ?? []).isEmpty)
                    .onTapGesture { nav.present(.filter(kind)) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.margin)
        .padding(.vertical, 16)
        .overlay(alignment: .bottom) {
            Rectangle().fill(Palette.divider).frame(height: 1)
        }
    }
}

private struct Pill: View {
    let label: String
    let isOn: Bool

    var body: some View {
        HStack(spacing: 4) {
            Text(label)
                .font(Typeface.display(14))
                .tracking(0.28)
            Image("icon-chevron-down").renderingMode(.template)
        }
        .foregroundStyle(isOn ? Palette.textDefault : Palette.filterInk)
        .padding(.horizontal, 12)
        .frame(height: 34)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: 8))
    }
}

/// `c/date` — day number, weekday, and a right-aligned location.
private struct DayHeader: View {
    let day: Day

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(day.number).frame(width: 14, alignment: .center)
            Text(day.date)
            Spacer(minLength: 0)
            Text(day.place)
        }
        .font(Typeface.display(12))
        .foregroundStyle(Palette.textDefault)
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
private struct SegmentRow: View {
    let segment: Segment

    /// 12 padding + text block + 12. With a subtitle the block is 14 (title
    /// cap) + 8 + 8 (subtitle cap) = 30, giving 54. Without one the icon's
    /// 16pt sets the floor instead of the 14pt title, giving 40.
    private var height: CGFloat { segment.subtitle == nil ? 40 : 54 }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(segment.kind.icon)
                .renderingMode(.template)
                .foregroundStyle(segment.kind.ink)
                .frame(width: 18, height: 16)

            VStack(alignment: .leading, spacing: 8) {
                // A cap box's bottom edge is the baseline, so aligning bottoms
                // is what sits the flight code on the title's baseline.
                HStack(alignment: .bottom, spacing: 8) {
                    CapText(segment.title, .display, 20)
                        .foregroundStyle(segment.titleInk)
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

            Circle().fill(segment.dot).frame(width: 6, height: 6)
                .frame(maxHeight: .infinity, alignment: .center)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: height, alignment: .top)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: Layout.tileRadius))
    }
}
