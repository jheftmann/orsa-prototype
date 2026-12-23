import SwiftUI
import UIKit

/// Pieces more than one page draws.

/// `c/dropdown` — grey until it is doing something, then black with a dot.
struct DropChip: View {
    let label: String?
    var symbol = "arrow.down"
    let isOn: Bool
    var offInk = Palette.controlLine
    /// Whether being on also shows the green dot.
    var dotted = true
    var action: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            if let label {
                Text(label)
                    .font(Typeface.display(14))
                    .tracking(0.28)
                    .fixedSize()
                    .foregroundStyle(isOn ? Palette.textDefault : offInk)
            }
            Image(systemName: symbol)
                .font(.system(size: label == nil ? 13 : 10, weight: .semibold))
                .foregroundStyle(isOn ? Palette.textDefault : offInk)
                .frame(width: 16, height: 16)
        }
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: 8))
        .overlay(alignment: .topTrailing) {
            if isOn && dotted {
                Circle().fill(Palette.added).frame(width: 6, height: 6).padding(6)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }
}

/// `./card sm` — 182x120, radius 18. No fill means the outlined ghost.
struct BookingTile: View {
    let booking: Booking
    let fill: Color?
    var onAssign: () -> Void
    var onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Image(booking.icon)
                    .renderingMode(.template)
                    .foregroundStyle(booking.segmentKind.ink)
                    .frame(width: 16, height: 16)
                Text(booking.category)
                    .font(Typeface.display(14))
                    .foregroundStyle(Palette.textDefault)
                Spacer(minLength: 0)
                // Only an unassigned booking has somewhere to be added.
                if booking.trip == nil {
                    Image(systemName: "plus")
                        .font(.system(size: 8, weight: .semibold))
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(Palette.textDefault, lineWidth: 1))
                        .contentShape(Rectangle().inset(by: -14))
                        .onTapGesture(perform: onAssign)
                }
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 4) {
                ForEach(booking.meta, id: \.self) { line in
                    Text(line).font(Typeface.meta(10))
                }
            }
            .foregroundStyle(Palette.cardMeta)
            .padding(.bottom, 8)

            Text(booking.title)
                .font(Typeface.display(18))
                .foregroundStyle(Palette.textDefault)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .frame(height: 120)
        .background {
            let shape = RoundedRectangle(cornerRadius: Layout.cardRadius)
            if let fill { shape.fill(fill) }
            else { shape.strokeBorder(Palette.ghostBorder, lineWidth: 1) }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onOpen)
    }
}

/// `c/trip card` — 370x160, radius 18. One weight throughout; only the run
/// colours change (spec F2).
struct TripCard: View {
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
        .contentShape(Rectangle())
    }

    private var sentence: Text {
        Text(trip.lead + " ").foregroundColor(Palette.textMuted)
        + Text(trip.name).foregroundColor(Palette.textSubtle)
        + Text(" " + trip.tail + " ").foregroundColor(Palette.textMuted)
        + Text(trip.days).foregroundColor(trip.soonness.color)
    }
}

/// Puts `text` on the pasteboard and shows a tick for a moment.
struct CopyGlyph: View {
    let text: String
    var ink = Palette.textDefault

    @State private var copied = false

    var body: some View {
        Image(systemName: copied ? "checkmark" : "square.on.square")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(ink)
            .frame(width: 16, height: 16)
            .contentShape(Rectangle().inset(by: -14))
            .onTapGesture {
                UIPasteboard.general.string = text
                copied = true
                Task { @MainActor in
                    try? await Task.sleep(for: .seconds(1.5))
                    copied = false
                }
            }
    }
}

/// `c/copyable` — the black pill, or the outlined field.
struct CopyField: View {
    let text: String
    var filled = false

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
                .font(Typeface.display(14))
                .lineLimit(1)
                .foregroundStyle(filled ? .white : Palette.controlLine)
            Spacer(minLength: 0)
            CopyGlyph(text: text, ink: filled ? .white : Palette.textDefault)
        }
        .padding(.horizontal, filled ? 24 : 12)
        .frame(height: 48)
        .background {
            if filled { Capsule().fill(Palette.textDefault) }
            else { RoundedRectangle(cornerRadius: 8).strokeBorder(Palette.controlLine, lineWidth: 1) }
        }
    }
}

/// `c/input` — an outlined field with its action at the right.
struct InputField: View {
    let prompt: String
    @Binding var text: String
    var symbol = "plus"
    var onCommit: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            TextField("", text: $text,
                      prompt: Text(prompt).foregroundColor(Palette.controlLine))
                .font(Typeface.display(14))
                .foregroundStyle(Palette.textDefault)
                .tint(Palette.textDefault)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(onCommit)
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(text.isEmpty ? Palette.controlLine : Palette.textDefault)
                .frame(width: 16, height: 16)
                .contentShape(Rectangle().inset(by: -14))
                .onTapGesture(perform: onCommit)
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Palette.controlLine, lineWidth: 1))
    }
}

/// Forward bookings here, or start planning. Home and a trip with nothing on it
/// both say it.
struct ForwardingHint: View {
    static let address = "you@orsa.world"

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("If you’ve already started making plans, forward confirmation emails to")
            CopyField(text: Self.address, filled: true)
            Text("Or, start planning your trip before booking.")
        }
        .font(Typeface.display(24))
        .foregroundStyle(Palette.hintInk)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
