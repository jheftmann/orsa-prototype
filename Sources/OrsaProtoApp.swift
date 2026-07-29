import SwiftUI
import Observation

@main
struct OrsaProtoApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

/// Navigation state lives in a reference type. Writing to `@State` from an
/// escaping closure held by a child view proved unreliable here — the write
/// landed but never invalidated the view.
@Observable
final class Nav {
    var open: Trip?
}

/// Owns the header so it is one persistent view across both screens — that's what
/// keeps "All trips" stationary while the rest of the breadcrumb fades in. It also
/// sits on the background layer, behind the cards, so cards can scroll over it.
struct RootView: View {
    @State private var nav = Nav()

    var body: some View {
        let size = Screen.size
        let headerBottom = Screen.top + Layout.headerBar
        let open = nav.open
        let isOpen = open != nil

        ZStack(alignment: .top) {
            Color.white

            Header(safeTop: Screen.top, trip: open) { nav.open = nil }
                .animation(Layout.present, value: isOpen)

            TripsList(headerBottom: headerBottom) { trip in nav.open = trip }
                .opacity(isOpen ? 0 : 1)
                .allowsHitTesting(!isOpen)
                .animation(Layout.present, value: isOpen)

            // Always in the hierarchy, parked off the bottom of the screen when
            // closed. Animating a plain offset is far more predictable than
            // relying on insertion transitions.
            TripDetailView(trip: open ?? Mock.trips[0],
                           width: size.width,
                           screenH: size.height,
                           headerBottom: headerBottom)
                .offset(y: isOpen ? 0 : size.height)
                .allowsHitTesting(isOpen)
                .animation(Layout.present, value: isOpen)
        }
        .frame(width: size.width, height: size.height)
        .ignoresSafeArea()
    }
}

struct Header: View {
    let safeTop: CGFloat
    let trip: Trip?
    var onBack: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Color.clear.frame(height: safeTop)
            HStack(spacing: 8) {
                Text("All trips")
                    .fontWeight(trip == nil ? .semibold : .regular)
                    .foregroundStyle(trip == nil ? .black : .black.opacity(0.4))
                    .onTapGesture { if trip != nil { onBack() } }

                if let trip {
                    HStack(spacing: 8) {
                        Text("/").foregroundStyle(.black.opacity(0.25))
                        Text("\(trip.name) detail").fontWeight(.semibold)
                    }
                    .transition(.opacity)
                }

                Spacer()
                Circle().fill(.brown.opacity(0.6)).frame(width: 20, height: 20)
            }
            .font(.system(size: 15))
            .padding(.horizontal, Layout.gutter)
            .frame(height: Layout.headerBar)
        }
        .background(Color.white)
    }
}
