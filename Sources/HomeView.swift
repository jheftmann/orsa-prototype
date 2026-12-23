import SwiftUI

/// Home. The nav lives in RootView so it persists across screens; this is
/// everything below it.
struct HomeView: View {
    let headerBottom: CGFloat
    let trips: [Trip]
    let bookings: [Booking]
    var onBooking: (Booking) -> Void
    var onAssign: (Booking) -> Void
    var onBookings: () -> Void
    var onOpen: (Trip) -> Void
    var onArchive: () -> Void

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.clear

            // Section headers and their "All →" links are baseline-aligned.
            // The design draws the second pair 3pt apart (spec F6); treated as
            // a slip and aligned here.
            SectionHeader(title: "Unassigned bookings", onAll: onBookings)
                .padding(.horizontal, Layout.margin)
                .offset(y: DesignY.capTop(136, 18))

            bookingStrip
                .offset(y: DesignY.fromTop(160))

            SectionHeader(title: "Upcoming trips", onAll: onArchive)
                .padding(.horizontal, Layout.margin)
                .offset(y: DesignY.capTop(310, 18))

            ForEach(Array(trips.prefix(2).enumerated()), id: \.element.id) { i, trip in
                TripCard(trip: trip)
                    .padding(.horizontal, Layout.margin)
                    .offset(y: DesignY.fromTop(335 + CGFloat(i) * 165))
                    .onTapGesture { onOpen(trip) }
            }

            // The archive row — the second way into a trip, and the reason the
            // breadcrumb has to render a path rather than a fixed parent.
            archiveRow
                .padding(.horizontal, Layout.margin)
                .offset(y: DesignY.fromTop(675))
                .onTapGesture(perform: onArchive)
        }
    }

    private var archiveRow: some View {
        HStack {
            Text("Past trips")
                .font(Typeface.display(18))
                .foregroundStyle(Palette.textDefault)
            Spacer(minLength: 0)
            Text("All →")
                .font(Typeface.display(16))
                .foregroundStyle(Palette.textMuted)
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }

    /// Genuinely scrolls — whether this row reads well under a thumb is one of
    /// the things the prototype is meant to answer.
    private var bookingStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(bookings) { booking in
                    BookingCard(booking: booking, onAssign: { onAssign(booking) })
                        .contentShape(Rectangle())
                        .onTapGesture { onBooking(booking) }
                }
            }
            .padding(.horizontal, Layout.margin)
        }
        .scrollClipDisabled()
        .frame(height: 110)
    }
}

private struct SectionHeader: View {
    let title: String
    var onAll: () -> Void

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(Typeface.display(18))
                .foregroundStyle(Palette.textDefault)
            Spacer(minLength: 0)
            Text("All →")
                .font(Typeface.display(16))
                .foregroundStyle(Palette.textMuted)
                .contentShape(Rectangle().inset(by: -12))
                .onTapGesture(perform: onAll)
        }
    }
}

/// `atom / timeline segment` — 182x110, radius 12.
private struct BookingCard: View {
    let booking: Booking
    var onAssign: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(booking.icon)
                    .renderingMode(.template)
                    .foregroundStyle(booking.labelInk)
                    .frame(height: booking.kind == .flight ? 14.6 : 12)
                Text(booking.label)
                    .font(Typeface.meta(10))
                    .foregroundStyle(booking.labelInk)
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 2) {
                ForEach(booking.meta, id: \.self) { line in
                    Text(line)
                        .font(Typeface.meta(10))
                        .foregroundStyle(booking.metaInk)
                }
            }
            .padding(.bottom, 8)

            Text(booking.title)
                .font(Typeface.display(18))
                .foregroundStyle(booking.ink)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 158, alignment: .leading)
        }
        .padding(12)
        .frame(width: 182, height: 110, alignment: .topLeading)
        .background(cardBackground)
        .overlay(alignment: .topTrailing) { plusButton.padding(12) }
    }

    @ViewBuilder private var cardBackground: some View {
        if let fill = booking.fill {
            RoundedRectangle(cornerRadius: Layout.tileRadius).fill(fill)
        } else {
            RoundedRectangle(cornerRadius: Layout.tileRadius)
                .strokeBorder(Palette.ghostBorder, lineWidth: 1)
        }
    }

    /// 36pt circle, 1pt stroke, 12pt plus. Assigns the booking to a trip.
    private var plusButton: some View {
        ZStack {
            Circle().strokeBorder(booking.ghost ? Palette.ghostPlus : Palette.textSubtle,
                                  lineWidth: 1)
            Image("icon-plus-small")
                .renderingMode(.template)
                .foregroundStyle(booking.ghost ? Palette.ghostPlusInk : Palette.textSubtle)
        }
        .frame(width: 36, height: 36)
        .contentShape(Circle())
        .onTapGesture(perform: onAssign)
    }
}

/// `atom / trip card` — 372x160, radius 18. One weight throughout; only the
/// run colours change (spec F2).
private struct TripCard: View {
    let trip: Trip

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(trip.dates)
                .font(Typeface.display(14))
                .tracking(0.28)
                .foregroundStyle(Palette.textMuted)

            Spacer(minLength: 0)

            sentence
                .font(Typeface.display(28))
                .lineSpacing(2.24)          // 28pt at 108%
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 320, alignment: .leading)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 160)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: Layout.cardRadius))
    }

    private var sentence: Text {
        Text(trip.lead + " ").foregroundColor(Palette.textMuted)
        + Text(trip.name).foregroundColor(Palette.textSubtle)
        + Text(" " + trip.tail + " ").foregroundColor(Palette.textMuted)
        + Text(trip.days).foregroundColor(trip.soonness.color)
    }
}
