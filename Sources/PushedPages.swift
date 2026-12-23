import SwiftUI

/// The archive. Reached from the past-trips row on home, and a second parent
/// for `trip` — which is the whole reason the breadcrumb renders a path.
struct TripsView: View {
    let trips: [Trip]
    let archived: Set<UUID>
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    var onOpen: (Trip) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            ForEach(trips) { trip in
                HStack {
                    Text(trip.name)
                        .font(Typeface.display(20))
                        .foregroundStyle(Palette.textDefault)
                    Spacer(minLength: 0)
                    Text(archived.contains(trip.id) ? "Archived · \(trip.dates)" : trip.dates)
                        .font(Typeface.display(14))
                        .tracking(0.28)
                        .foregroundStyle(Palette.textMuted)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.cardBG,
                            in: RoundedRectangle(cornerRadius: Layout.tileRadius))
                .contentShape(Rectangle())
                .onTapGesture { onOpen(trip) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.margin)
        .padding(.top, 16)
        .frame(width: width, height: screenH - headerBottom, alignment: .topLeading)
        .background(Palette.pageBG)
        .offset(y: headerBottom)
    }
}

/// Designed but unreachable — there is no entry point for it yet, which is a
/// gap in the designs rather than in the build. Built so it is ready when one
/// appears.
struct BookingsView: View {
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    let bookings: [Booking]
    var onOpen: (Booking) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(bookings) { booking in
                HStack(spacing: 8) {
                    Image(booking.icon)
                        .renderingMode(.template)
                        .foregroundStyle(booking.labelInk)
                        .frame(width: 18, height: 16)
                    Text(booking.title)
                        .font(Typeface.display(20))
                        .foregroundStyle(Palette.textDefault)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Palette.cardBG,
                            in: RoundedRectangle(cornerRadius: Layout.tileRadius))
                .contentShape(Rectangle())
                .onTapGesture { onOpen(booking) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.margin)
        .padding(.top, 16)
        .frame(width: width, height: screenH - headerBottom, alignment: .topLeading)
        .background(Palette.pageBG)
        .offset(y: headerBottom)
    }
}
