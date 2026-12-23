import SwiftUI

/// Home (915:33765; empty 853:4880). The nav lives in RootView so it persists
/// across screens; this is everything below it.
struct HomeView: View {
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    let trips: [Trip]
    /// Whether anything is past or archived.
    let hasArchive: Bool
    let bookings: [Booking]
    var onBooking: (Booking) -> Void
    var onAssign: (Booking) -> Void
    var onBookings: () -> Void
    var onOpen: (Trip) -> Void
    var onArchive: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if !bookings.isEmpty {
                    // The design draws no way into Bookings; "All →" is ours.
                    heading("New bookings", onAll: onBookings)
                        .padding(.top, 23)
                    bookingStrip.padding(.top, 16)
                }

                if trips.isEmpty {
                    ForwardingHint()
                        .padding(.horizontal, Layout.margin)
                        .padding(.top, 24)
                } else {
                    heading("Your trips")
                        .padding(.top, bookings.isEmpty ? 23 : 39)
                }

                VStack(spacing: 4) {
                    ForEach(trips) { trip in
                        TripCard(trip: trip).onTapGesture { onOpen(trip) }
                    }
                    if hasArchive { archiveRow }
                }
                .padding(.horizontal, Layout.margin)
                .padding(.top, 16)
            }
            // Clear of the add button.
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .frame(width: width, height: screenH - headerBottom)
        .offset(y: headerBottom)
    }

    private func heading(_ title: String, onAll: (() -> Void)? = nil) -> some View {
        HStack(alignment: .top) {
            CapText(title, .display, 18)
                .foregroundStyle(Palette.metaInk)
            Spacer(minLength: 0)
            if let onAll {
                CapText("All →", .display, 16)
                    .foregroundStyle(Palette.textMuted)
                    .contentShape(Rectangle().inset(by: -16))
                    .onTapGesture(perform: onAll)
            }
        }
        .padding(.horizontal, Layout.margin)
    }

    /// The second way into a trip, and the reason the breadcrumb has to render
    /// a path rather than a fixed parent.
    private var archiveRow: some View {
        HStack {
            Text("Past and archived trips")
                .font(Typeface.display(16))
                .foregroundStyle(Palette.metaInk)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.controlLine)
        }
        .padding(.horizontal, 16)
        .frame(height: 48)
        .overlay(RoundedRectangle(cornerRadius: Layout.cardRadius)
            .strokeBorder(Palette.hairline, lineWidth: 1))
        .contentShape(Rectangle())
        .onTapGesture(perform: onArchive)
    }

    /// Genuinely scrolls — whether this row reads well under a thumb is one of
    /// the things the prototype is meant to answer.
    private var bookingStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(bookings) { booking in
                    BookingTile(booking: booking, fill: booking.fill,
                                onAssign: { onAssign(booking) },
                                onOpen: { onBooking(booking) })
                        .frame(width: 182)
                }
            }
            .padding(.horizontal, Layout.margin)
        }
    }
}
