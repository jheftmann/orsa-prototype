import SwiftUI

/// Bookings (962:19093): the unassigned strip over a grid of everything on a
/// trip. Filtered (900:13017) and searched (901:13890) it becomes a list.
struct BookingsView: View {
    let nav: Nav
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            filterBar
            ScrollView {
                if nav.isNarrowed { list } else { overview }
            }
            .scrollIndicators(.hidden)
            // The search sheet handles the keyboard itself.
            .ignoresSafeArea(.keyboard)
        }
        .frame(width: width, height: screenH - headerBottom, alignment: .top)
        .background(Palette.pageBG)
        .offset(y: headerBottom)
    }

    private var filterBar: some View {
        // Two groups: at 402 wide the design leaves 1pt between them.
        HStack(spacing: 0) {
            HStack(spacing: 4) {
                ForEach(FilterKind.allCases, id: \.self) { kind in
                    chip(kind.rawValue.capitalized,
                         isOn: !(nav.bookingFilters[kind] ?? []).isEmpty) {
                        nav.present(.filter(kind))
                    }
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                chip(nil, symbol: "magnifyingglass", isOn: !nav.search.isEmpty) {
                    nav.present(.search)
                }
                chip("Sort", isOn: nav.sort != .newest) { nav.present(.sort) }
            }
        }
        .padding(.horizontal, Layout.margin)
        .padding(.vertical, 16)
    }

    /// `c/dropdown` — grey until it is doing something, then black with a dot.
    private func chip(_ label: String?, symbol: String = "arrow.down", isOn: Bool,
                      action: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            if let label {
                Text(label)
                    .font(Typeface.display(14))
                    .tracking(0.28)
                    .fixedSize()
                    .foregroundStyle(isOn ? Palette.textDefault : Palette.controlLine)
            }
            Image(systemName: symbol)
                .font(.system(size: label == nil ? 13 : 10, weight: .semibold))
                .foregroundStyle(isOn ? Palette.textDefault : Palette.controlLine)
                .frame(width: 16, height: 16)
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .topTrailing) {
            if isOn {
                Circle().fill(Palette.added).frame(width: 6, height: 6).padding(6)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 0) {
            let loose = nav.found.filter { $0.trip == nil }
            if !loose.isEmpty {
                CapText("Unassigned bookings", .display, 18)
                    .foregroundStyle(Palette.metaInk)
                    .padding(.horizontal, Layout.margin)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(loose) { booking in
                            card(booking, fill: booking.fill)
                                .frame(width: 182)
                        }
                    }
                    .padding(.horizontal, Layout.margin)
                }
                .padding(.top, 16)
                .padding(.bottom, 53)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 5), GridItem(.flexible())],
                      spacing: 4) {
                ForEach(nav.found.filter { $0.trip != nil }) { booking in
                    card(booking, fill: booking.kind == .hotel ? Palette.hotelCard
                                                               : Palette.cardBG)
                }
            }
            .padding(.horizontal, Layout.margin)
        }
        // Clear of the add button.
        .padding(.bottom, 96)
    }

    /// `./card sm` — 182x120, radius 18. No fill means the outlined ghost.
    private func card(_ booking: Booking, fill: Color?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Image(booking.icon)
                    .renderingMode(.template)
                    .foregroundStyle(booking.segmentKind.ink)
                    .frame(width: 16, height: 16)
                Text(booking.category)
                    .font(Typeface.display(14))
                    .foregroundStyle(Palette.textDefault)
                Spacer(minLength: 0)
                // Only an unassigned booking has somewhere to be added.
                if booking.trip == nil {
                    Image(systemName: "plus")
                        .font(.system(size: 8, weight: .semibold))
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(Palette.textDefault, lineWidth: 1))
                        .contentShape(Rectangle().inset(by: -14))
                        .onTapGesture { nav.askToAssign(booking) }
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(booking.meta, id: \.self) { line in
                    Text(line).font(Typeface.meta(10))
                }
            }
            .foregroundStyle(Palette.cardMeta)
            .padding(.bottom, 8)

            Text(booking.title)
                .font(Typeface.display(18))
                .foregroundStyle(Palette.textDefault)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 120)
        .background {
            let shape = RoundedRectangle(cornerRadius: Layout.cardRadius)
            if let fill { shape.fill(fill) }
            else { shape.strokeBorder(Palette.ghostBorder, lineWidth: 1) }
        }
        .contentShape(Rectangle())
        .onTapGesture { nav.open(booking) }
    }

    private var list: some View {
        LazyVStack(spacing: 2) {
            ForEach(nav.found) { booking in
                SegmentRow(segment: booking.segment)
                    .opacity(nav.matches(booking) ? 1 : 0.3)
                    .contentShape(Rectangle())
                    .onTapGesture { nav.open(booking) }
            }
            if nav.found.isEmpty {
                Text("No bookings match “\(nav.search)”")
                    .font(Typeface.display(16))
                    .foregroundStyle(Palette.textMuted)
                    .padding(.top, 24)
            }
        }
        .padding(.horizontal, Layout.margin)
        .padding(.bottom, 96)
    }
}
