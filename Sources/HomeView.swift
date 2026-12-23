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
    var onPlan: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // With no trips and nothing new, the hint below is the whole page.
                if !bookings.isEmpty || !trips.isEmpty {
                    // The design draws no way into Bookings; "All →" is ours.
                    heading("New bookings", onAll: onBookings)
                        .padding(.top, 23)
                    if bookings.isEmpty {
                        noBookings.padding(.top, 16)
                    } else {
                        bookingStrip.padding(.top, 16)
                    }
                }

                if trips.isEmpty {
                    HomeHint(onPlan: onPlan)
                        .padding(.horizontal, Layout.margin)
                        .padding(.top, 24)
                } else {
                    heading("Your trips")
                        .padding(.top, 39)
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

    /// 976:28296.
    private var noBookings: some View {
        VStack(alignment: .leading, spacing: 0) {
            CapText("You have no new bookings", .display, 18)
            Spacer(minLength: 0)
            CapText("Forward bookings to \(ForwardingHint.address)", .display, 10)
        }
        .foregroundStyle(Palette.controlLine)
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 120)
        .overlay(RoundedRectangle(cornerRadius: 18)
            .strokeBorder(Palette.hairline, style: StrokeStyle(lineWidth: 1, dash: [8, 6])))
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

/// Home with no trips (853:4880).
private struct HomeHint: View {
    var onPlan: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 0) {
                Text("If you’ve already started making plans, forward confirmation emails to")
                HStack(spacing: 8) {
                    Text(verbatim: ForwardingHint.address)
                        .underline()
                        .foregroundStyle(Palette.textDefault)
                    CopyGlyph(text: ForwardingHint.address, ink: Palette.cardBG)
                        .frame(width: 32, height: 32)
                        .background(Palette.textDefault, in: Circle())
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    HStack(spacing: 8) {
                        (Text("Or, ")
                         + Text("start planning").foregroundColor(Palette.textDefault))
                        Image(systemName: "plus")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.cardBG)
                            .frame(width: 32, height: 32)
                            .background(Palette.textDefault, in: Circle())
                    }
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onPlan)
                    Text("your")
                }
                Text("trip before booking.")
            }
        }
        .font(Typeface.display(24))
        .foregroundStyle(Palette.hintInk)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
