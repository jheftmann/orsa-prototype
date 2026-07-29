import SwiftUI

struct TripDetailView: View {
    let trip: Trip
    var onBack: () -> Void

    @State private var expanded: Panel = .itinerary
    @State private var scrollOffset: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let safeTop = SafeArea.top
            let safeBottom = SafeArea.bottom
            let screenH = geo.size.height
            let headerBottom = safeTop + Layout.headerBar

            let behind = Panel.allCases.filter { $0.rawValue < expanded.rawValue }
            let inFront = Panel.allCases.filter { $0.rawValue > expanded.rawValue }

            ZStack(alignment: .top) {
                Color.white

                Header(safeTop: safeTop, trip: trip, onBack: onBack)

                // Drawn back to front. Every panel is a full-height solid card; what
                // makes one look like a sliver is simply the card in front of it
                // starting lower down.
                ForEach(Panel.allCases) { panel in
                    PanelCard(
                        panel: panel,
                        isExpanded: panel == expanded,
                        top: top(for: panel,
                                 behind: behind,
                                 inFront: inFront,
                                 headerBottom: headerBottom,
                                 screenH: screenH,
                                 safeBottom: safeBottom),
                        screenH: screenH,
                        onScroll: { scrollOffset = $0 },
                        onTap: {
                            scrollOffset = 0
                            withAnimation(Layout.slide) { expanded = panel }
                        }
                    )
                }

                fab(screenH: screenH, width: geo.size.width, safeBottom: safeBottom)
            }
            .frame(width: geo.size.width, height: screenH)
        }
        .ignoresSafeArea()
    }

    private func top(for panel: Panel,
                     behind: [Panel],
                     inFront: [Panel],
                     headerBottom: CGFloat,
                     screenH: CGFloat,
                     safeBottom: CGFloat) -> CGFloat {
        if let i = behind.firstIndex(of: panel) {
            // Slides up as the expanded card scrolls, then clamps under the header.
            return max(headerBottom,
                       headerBottom + CGFloat(i) * Layout.sliver - scrollOffset * Layout.sliverParallax)
        }
        if let j = inFront.firstIndex(of: panel) {
            // Docked to the bottom; never moves.
            return screenH - safeBottom - CGFloat(inFront.count - j) * Layout.sliver
        }
        return headerBottom + CGFloat(behind.count) * Layout.sliver
    }

    private func fab(screenH: CGFloat, width: CGFloat, safeBottom: CGFloat) -> some View {
        Circle()
            .fill(Color(red: 0.89, green: 0.36, blue: 0.32))
            .frame(width: Layout.fabSize, height: Layout.fabSize)
            .padding(.trailing, 24)
            .padding(.bottom, safeBottom + 12)
            .frame(width: width, height: screenH, alignment: .bottomTrailing)
    }
}

/// One panel. Identical view structure whether expanded or collapsed — only `top`
/// changes — so switching panels animates as a slide instead of a swap.
private struct PanelCard: View {
    let panel: Panel
    let isExpanded: Bool
    let top: CGFloat
    let screenH: CGFloat
    var onScroll: (CGFloat) -> Void
    var onTap: () -> Void

    @State private var position = ScrollPosition(edge: .top)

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
        .onChange(of: isExpanded) { _, nowExpanded in
            if !nowExpanded { position.scrollTo(edge: .top) }
        }
        .onTapGesture { if !isExpanded { onTap() } }
    }
}

private struct Header: View {
    let safeTop: CGFloat
    let trip: Trip
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: safeTop)
            HStack(spacing: 8) {
                Text("All trips")
                    .foregroundStyle(.black.opacity(0.4))
                    .onTapGesture(perform: onBack)
                Text("/").foregroundStyle(.black.opacity(0.25))
                Text("\(trip.name) detail").fontWeight(.semibold)
                Spacer()
                Circle().fill(.brown.opacity(0.6)).frame(width: 20, height: 20)
            }
            .font(.system(size: 15))
            .padding(.horizontal, 16)
            .frame(height: Layout.headerBar)
        }
        .background(Color.white)
    }
}
