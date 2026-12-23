import SwiftUI

/// All trips (938:40603). Reached from the archive row on home, and a second
/// parent for `trip` — which is why the breadcrumb renders a path.
struct TripsView: View {
    let upcoming: [Trip]
    /// Past and archived.
    let earlier: [Trip]
    let archived: Set<UUID>
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    var onOpen: (Trip) -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                CapText("Your trips", .display, 18)
                    .foregroundStyle(Palette.metaInk)
                    .padding(.top, 23)
                VStack(spacing: 4) {
                    ForEach(upcoming) { trip in
                        TripCard(trip: trip).onTapGesture { onOpen(trip) }
                    }
                    ForEach(earlier) { trip in
                        row(trip).onTapGesture { onOpen(trip) }
                    }
                }
                .padding(.top, 16)
            }
            .padding(.horizontal, Layout.margin)
            .padding(.bottom, 120)
        }
        .scrollIndicators(.hidden)
        .frame(width: width, height: screenH - headerBottom)
        .background(Palette.pageBG)
        .offset(y: headerBottom)
    }

    private func row(_ trip: Trip) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(archived.contains(trip.id) ? "\(trip.dates) · Archived" : trip.dates)
                .font(Typeface.display(14))
                .tracking(0.28)
                .foregroundStyle(Palette.textMuted)
            Spacer(minLength: 0)
            Text(trip.name)
                .font(Typeface.display(24))
                .foregroundStyle(Palette.textDefault)
                .lineLimit(1)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 82)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: Layout.cardRadius))
        .contentShape(Rectangle())
    }
}
