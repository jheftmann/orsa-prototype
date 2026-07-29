import SwiftUI

/// Just the list — the header lives in RootView so it persists across screens.
struct TripsList: View {
    let headerBottom: CGFloat
    var onOpen: (Trip) -> Void

    var body: some View {
        VStack(spacing: 12) {
            ForEach(Mock.trips) { trip in
                VStack(alignment: .leading, spacing: 6) {
                    Text(trip.name).font(.system(size: 15, weight: .medium))
                    Text(trip.dates).font(.system(size: 13)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 95, alignment: .topLeading)
                .padding(14)
                .background(Color(white: 0.95), in: RoundedRectangle(cornerRadius: 12))
                .contentShape(Rectangle())
                .onTapGesture { onOpen(trip) }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.gutter)
        .padding(.top, headerBottom + 20)
    }
}
