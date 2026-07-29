import SwiftUI

struct AllTripsView: View {
    var onOpen: (Trip) -> Void

    var body: some View {
        GeometryReader { geo in
            let safeTop = SafeArea.top

            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    Color.clear.frame(height: safeTop)
                    HStack {
                        Text("All trips").font(.system(size: 17, weight: .semibold))
                        Spacer()
                        Circle().fill(.brown.opacity(0.6)).frame(width: 20, height: 20)
                    }
                    .padding(.horizontal, 16)
                    .frame(height: Layout.headerBar)
                }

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
                }
                .padding(.horizontal, 15)
                .padding(.top, 20)

                Spacer()
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .background(Color.white)
        }
        .ignoresSafeArea()
    }
}
