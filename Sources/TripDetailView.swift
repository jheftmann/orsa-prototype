import SwiftUI
import Observation

/// Same reason as `Nav` — writes from a child's escaping closure need a
/// reference type to reliably invalidate the view.
@Observable
final class Stack {
    var expanded: Panel = .itinerary
    var scrollOffset: CGFloat = 0
}

/// The card stack only. The header is owned by RootView and sits behind these.
struct TripDetailView: View {
    let trip: Trip
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    /// Gap between stacked slivers. Compressed while the create sheet is open so
    /// the stack tightens toward the header instead of sliding off it.
    let sliverSpacing: CGFloat

    @State private var stack = Stack()

    var body: some View {
        let safeBottom = Screen.bottom
        let expanded = stack.expanded
        let scrollOffset = stack.scrollOffset
        let behind = Panel.allCases.filter { $0.rawValue < expanded.rawValue }
        let inFront = Panel.allCases.filter { $0.rawValue > expanded.rawValue }

        ZStack(alignment: .top) {
            // Drawn back to front. Every panel is a full-height solid card; what
            // makes one look like a sliver is simply the card in front of it
            // starting lower down.
            // Listed explicitly rather than via ForEach: ForEach reused its
            // children and stopped re-invoking the builder, so the cards kept
            // stale positions when `expanded` changed.
            card(.notifications, expanded, behind, inFront, screenH, safeBottom, scrollOffset)
            card(.map, expanded, behind, inFront, screenH, safeBottom, scrollOffset)
            card(.itinerary, expanded, behind, inFront, screenH, safeBottom, scrollOffset)
        }
        // `.top` matters: without it the frame centres the stack vertically, and
        // since the cards' offsets don't contribute to layout height, the whole
        // stack drifts down by half the leftover space.
        .frame(width: width, height: screenH, alignment: .top)
    }

    private func card(_ panel: Panel,
                      _ expanded: Panel,
                      _ behind: [Panel],
                      _ inFront: [Panel],
                      _ screenH: CGFloat,
                      _ safeBottom: CGFloat,
                      _ scrollOffset: CGFloat) -> some View {
        PanelCard(
            panel: panel,
            expanded: expanded,
            top: top(for: panel,
                     behind: behind,
                     inFront: inFront,
                     screenH: screenH,
                     safeBottom: safeBottom,
                     scrollOffset: scrollOffset),
            screenH: screenH,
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
                     screenH: CGFloat,
                     safeBottom: CGFloat,
                     scrollOffset: CGFloat) -> CGFloat {
        if let i = behind.firstIndex(of: panel) {
            // Slides up as the expanded card scrolls, then clamps under the header.
            // The first one never moves — it's already at the header.
            return max(headerBottom,
                       headerBottom + CGFloat(i) * sliverSpacing - scrollOffset * Layout.sliverParallax)
        }
        if let j = inFront.firstIndex(of: panel) {
            // Docked to the bottom; never moves.
            return screenH - safeBottom - CGFloat(inFront.count - j) * Layout.sliver
        }
        return headerBottom + CGFloat(behind.count) * sliverSpacing
    }
}

/// One panel. Identical view structure whether expanded or collapsed — only `top`
/// changes — so switching panels animates as a slide instead of a swap.
private struct PanelCard: View {
    let panel: Panel
    let expanded: Panel
    let top: CGFloat
    let screenH: CGFloat
    var onScroll: (CGFloat) -> Void
    var onTap: () -> Void

    @State private var position = ScrollPosition(edge: .top)

    private var isExpanded: Bool { panel == expanded }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(panel.title)
                    .font(.system(size: 13))
                    .padding(.top, 14)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .frame(height: screenH + Layout.overscroll)
            .background(panel.color, in: UnevenRoundedRectangle(
                topLeadingRadius: Layout.cardCorner, topTrailingRadius: Layout.cardCorner))
        }
        .scrollPosition($position)
        .scrollDisabled(!isExpanded)
        .scrollIndicators(.hidden)
        // The card body keeps drawing past its frame, so it stays a solid layer all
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
}
