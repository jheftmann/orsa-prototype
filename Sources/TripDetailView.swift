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
            let expandedTop = headerBottom + CGFloat(behind.count) * Layout.sliver
            let dock = CGFloat(inFront.count) * Layout.sliver

            ZStack(alignment: .top) {
                Color.white

                Header(safeTop: safeTop, trip: trip, onBack: onBack)

                ForEach(Panel.allCases) { panel in
                    if panel == expanded {
                        expandedCard(panel,
                                     top: expandedTop,
                                     screenH: screenH,
                                     bottomInset: dock + safeBottom)
                    } else if let i = behind.firstIndex(of: panel) {
                        sliver(panel, height: Layout.sliver)
                            .offset(y: max(headerBottom,
                                           headerBottom + CGFloat(i) * Layout.sliver
                                               - scrollOffset * Layout.sliverParallax))
                    } else if let j = inFront.firstIndex(of: panel) {
                        let isLast = j == inFront.count - 1
                        sliver(panel, height: Layout.sliver + (isLast ? safeBottom : 0))
                            .offset(y: screenH - safeBottom - CGFloat(inFront.count - j) * Layout.sliver)
                    }
                }

                fab(screenH: screenH, width: geo.size.width, safeBottom: safeBottom)
            }
            .frame(width: geo.size.width, height: screenH)
        }
        .ignoresSafeArea()
    }

    private func expandedCard(_ panel: Panel, top: CGFloat, screenH: CGFloat, bottomInset: CGFloat) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                Text(panel.title)
                    .font(.system(size: 13))
                    .padding(.top, 14)
                    .padding(.bottom, 12)
                PanelContent(panel: panel)
            }
            .frame(maxWidth: .infinity, minHeight: screenH - top - bottomInset, alignment: .top)
            .padding(.bottom, bottomInset)
            .background(panel.color, in: UnevenRoundedRectangle(
                topLeadingRadius: Layout.cardCorner, topTrailingRadius: Layout.cardCorner))
        }
        .scrollIndicators(.hidden)
        // Let the card body draw past the top of its frame, so it rides up over the
        // slivers and the header while the frame itself stays below them (keeping
        // the slivers tappable).
        .scrollClipDisabled()
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, v in
            scrollOffset = v
        }
        .frame(height: screenH - top)
        .offset(y: top)
    }

    private func sliver(_ panel: Panel, height: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text(panel.title)
                .font(.system(size: 13))
                .padding(.top, 14)
            Spacer(minLength: 0)
        }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(panel.color, in: UnevenRoundedRectangle(
                topLeadingRadius: Layout.cardCorner, topTrailingRadius: Layout.cardCorner))
            .contentShape(Rectangle())
            .onTapGesture {
                scrollOffset = 0
                withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                    expanded = panel
                }
            }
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
