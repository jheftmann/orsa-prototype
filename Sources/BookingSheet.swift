import SwiftUI

/// Booking detail (898:7021, changed values 975:24206), in a scrolling sheet.
struct BookingContent: View {
    let nav: Nav
    let restTop: CGFloat
    let size: CGSize
    let keyboard: Keyboard

    /// Typed but not yet saved, keyed by section and label.
    @State private var draft: [String: String] = [:]
    @FocusState private var editing: String?

    var body: some View {
        ZStack {
            if let booking = nav.booking {
                ScrollingSheet(title: booking.title, restTop: restTop, size: size,
                               keyboard: keyboard, focused: editing,
                               onClose: nav.dismissSheet) {
                    VStack(spacing: 12) {
                        summary(booking)
                        ForEach(booking.groups) { group(booking, $0) }
                        actions(booking)
                    }
                }
                // A different booking starts at the top with nothing typed.
                .id(booking.id)
                // It arrives as the sheet starts to rise, and must not fade.
                .transition(.identity)
            }
        }
        .frame(width: size.width, height: size.height)
        .onChange(of: nav.booking?.id) { draft = [:] }
        .onChange(of: nav.sheets.contains(.booking)) { draft = [:] }
        .onChange(of: nav.sheets.last) { _, top in
            if top != .booking { editing = nil }
        }
    }

    private func summary(_ booking: BookingDetail) -> some View {
        VStack(spacing: 0) {
            hairline.padding(.bottom, 16)
            row("Status") {
                // Orange as drawn; "Not confirmed" isn't drawn.
                let ink = booking.confirmed ? Palette.changed : Palette.planning
                Text(booking.confirmed ? "Confirmed" : "Not confirmed")
                    .font(Typeface.display(10))
                    .foregroundStyle(ink)
                    .padding(.horizontal, 8)
                    .frame(height: 23)
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(ink, lineWidth: 1))
            }
            row("Confirmation") { value(booking.confirmation) }
            // Only a confirmation can be moved; the move dialog (915:31326)
            // is the assign sheet.
            let movable = nav.bookings.first { $0.id == booking.id }
            row("Trip") {
                HStack(spacing: 6) {
                    value(booking.trip)
                    if movable != nil {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(Palette.controlLine)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture { if let movable { nav.askToAssign(movable) } }
            row("Type") { value(booking.type) }
            row("Traveler") { value(booking.traveler) }
        }
    }

    private func group(_ booking: BookingDetail, _ group: BookingDetail.Group) -> some View {
        let keys = group.fields.map { "\(group.id).\($0.id)" }
        let dirty = keys.contains { draft[$0] != nil }
        return VStack(spacing: 0) {
            hairline
            HStack {
                Text(group.title).foregroundStyle(Palette.textDefault)
                Spacer(minLength: 0)
                Text("Save")
                    .foregroundStyle(dirty ? Palette.textDefault : Palette.metaInk)
                    .contentShape(Rectangle().inset(by: -12))
                    .onTapGesture { save(booking, keys: keys, group: group) }
            }
            .font(Typeface.display(18))
            .frame(height: 54)

            ForEach(group.fields) { field in
                editable(booking, field, key: "\(group.id).\(field.id)")
            }
        }
    }

    private func editable(_ booking: BookingDetail, _ field: BookingDetail.Field,
                          key: String) -> some View {
        let saved = nav.edit(booking.id, key)
        let text = Binding(get: { draft[key] ?? saved ?? field.value },
                           set: { new in
                               draft[key] = new == (saved ?? field.value) ? nil : new
                           })
        return row(field.label) {
            VStack(alignment: .leading, spacing: 4) {
                TextField("–", text: text)
                    .font(Typeface.display(14))
                    .foregroundStyle(saved == nil ? Palette.textDefault : Palette.changed)
                    .tint(Palette.textDefault)
                    .focused($editing, equals: key)
                    .submitLabel(.done)
                if saved != nil {
                    Text(field.value.isEmpty ? "–" : field.value)
                        .font(Typeface.display(14))
                        .foregroundStyle(Palette.controlLine)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { editing = key }
        .id(key)
    }

    private func save(_ booking: BookingDetail, keys: [String], group: BookingDetail.Group) {
        for (key, field) in zip(keys, group.fields) {
            guard let new = draft.removeValue(forKey: key) else { continue }
            nav.save(booking.id, key, new == field.value ? nil : new)
        }
        editing = nil
    }

    private func actions(_ booking: BookingDetail) -> some View {
        VStack(spacing: 0) {
            hairline
            if booking.hasEmail {
                ListRow(symbol: "xmark", label: "Show booking email", ink: Palette.controlLine)
                    .onTapGesture { nav.present(.bookingEmail) }
            }
            ListRow(symbol: "xmark", label: "Delete booking", ink: Palette.destructive,
                    isLast: true)
                .onTapGesture { nav.askToDelete(.booking) }
        }
    }

    private func row<Value: View>(_ label: String,
                                  @ViewBuilder value: () -> Value) -> some View {
        HStack(spacing: 0) {
            Text(label)
                .font(Typeface.display(14))
                .foregroundStyle(Palette.controlLine)
                .frame(width: 134, alignment: .leading)
            value()
            Spacer(minLength: 0)
        }
        .frame(minHeight: 34)
    }

    private func value(_ text: String) -> some View {
        Text(text)
            .font(Typeface.display(14))
            .foregroundStyle(Palette.textDefault)
    }

    private var hairline: some View {
        Rectangle().fill(Palette.hairline).frame(height: 1)
    }
}

/// "Booking email" (901:19175). The design shows a real email; this is a stand-in.
struct BookingEmailContent: View {
    let booking: BookingDetail?
    let restTop: CGFloat
    let size: CGSize
    let keyboard: Keyboard
    var onClose: () -> Void

    var body: some View {
        ScrollingSheet(title: "Booking email", restTop: restTop, size: size,
                       keyboard: keyboard, onClose: onClose) {
            Text(verbatim: """
                From: reservations@example.com
                Subject: Your booking is confirmed

                Hi Traveler,

                Thanks for booking. \(booking?.title ?? "") is confirmed.

                Confirmation code: \(booking?.confirmation ?? "")

                Keep this email for your records.
                """)
                .font(Typeface.meta(12))
                .foregroundStyle(Palette.textSubtle)
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
