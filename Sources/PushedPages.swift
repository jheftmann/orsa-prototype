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
