import SwiftUI

struct PanelContent: View {
    let panel: Panel

    var body: some View {
        switch panel {
        case .notifications: notifications
        case .map: map
        case .itinerary: itinerary
        }
    }

    private var notifications: some View {
        VStack(spacing: 8) {
            ForEach(Array(Mock.notifications.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.0).font(.system(size: 13, weight: .semibold))
                    Text(item.1).font(.system(size: 13)).foregroundStyle(.black.opacity(0.6))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal, 15)
    }

    private var map: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.4))
                Path { p in
                    p.move(to: CGPoint(x: 40, y: 200))
                    p.addCurve(to: CGPoint(x: 300, y: 60),
                               control1: CGPoint(x: 140, y: 170),
                               control2: CGPoint(x: 190, y: 90))
                }
                .stroke(.black.opacity(0.35), style: StrokeStyle(lineWidth: 2, dash: [6, 5]))
                ForEach([CGPoint(x: 40, y: 200), CGPoint(x: 190, y: 128), CGPoint(x: 300, y: 60)], id: \.x) { pt in
                    Circle().fill(.black.opacity(0.7)).frame(width: 10, height: 10).position(pt)
                }
            }
            .frame(height: 300)

            ForEach(Array(Mock.segments.enumerated()), id: \.offset) { _, seg in
                HStack(spacing: 10) {
                    Circle().fill(.black.opacity(0.55)).frame(width: 8, height: 8)
                    Text(seg.1).font(.system(size: 13))
                    Spacer()
                    Text(seg.2).font(.system(size: 12)).foregroundStyle(.black.opacity(0.5))
                }
                .padding(.vertical, 10)
                .padding(.horizontal, 12)
                .background(.white.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal, 15)
    }

    private var itinerary: some View {
        VStack(spacing: 10) {
            ForEach(Array(Mock.segments.enumerated()), id: \.offset) { _, seg in
                VStack(alignment: .leading, spacing: 6) {
                    Text(seg.0.uppercased())
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.black.opacity(0.45))
                    Text(seg.1).font(.system(size: 15, weight: .medium))
                    Text(seg.2).font(.system(size: 13)).foregroundStyle(.black.opacity(0.6))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal, 15)
    }
}
