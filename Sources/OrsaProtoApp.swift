import SwiftUI

@main
struct OrsaProtoApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @State private var open: Trip?

    var body: some View {
        ZStack {
            AllTripsView { open = $0 }
            if let trip = open {
                TripDetailView(trip: trip) { open = nil }
                    .transition(.move(edge: .trailing))
            }
        }
        .animation(.easeInOut(duration: 0.28), value: open?.id)
    }
}
