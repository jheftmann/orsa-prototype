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
                    DropChip(label: kind.rawValue.capitalized,
                             isOn: !(nav.bookingFilters[kind] ?? []).isEmpty) {
                        nav.present(.filter(kind))
                    }
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                DropChip(label: nil, symbol: "magnifyingglass", isOn: !nav.search.isEmpty) {
                    nav.present(.search)
                }
                DropChip(label: "Sort", isOn: nav.sort != .newest) { nav.present(.sort) }
            }
        }
        .padding(.horizontal, Layout.margin)
        .padding(.vertical, 16)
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

    private func card(_ booking: Booking, fill: Color?) -> some View {
        BookingTile(booking: booking, fill: fill,
                    onAssign: { nav.askToAssign(booking) },
                    onOpen: { nav.open(booking) })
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
