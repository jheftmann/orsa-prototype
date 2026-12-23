import SwiftUI

/// Account (956:13670). Nothing is stored: what is typed lasts until the app
/// closes. The design draws no editing states, so these are the smallest that
/// work.
struct SettingsView: View {
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat
    let keyboard: Keyboard

    private static let travelerFields = ["Name", "Date of birth", "Reward program",
                                         "Passport no.", "Known Traveler Number"]

    @State private var senders = ["accountemail@email.com"]
    @State private var newSender = ""
    @State private var editingSenders = false
    @State private var drafts: [String: String] = [:]
    @State private var saved: [String: String] = [:]
    @State private var editingTraveler = false
    @FocusState private var focused: String?

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 16) {
                    section("Forwarding address") {
                        CopyField(text: ForwardingHint.address, filled: true)
                    }
                    section("Allowed senders", editing: $editingSenders) { senderList }
                    section("Traveler information", editing: $editingTraveler) { traveler }
                    section("Account") { account }
                    Text("Orsa prototype")
                        .font(Typeface.meta(10))
                        .foregroundStyle(Palette.controlLine)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                }
                .padding(.horizontal, Layout.margin)
                .padding(.top, 24)
                .padding(.bottom, 48 + keyboard.height)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
            // The root ignores the keyboard, so bring the field up ourselves.
            .onChange(of: keyboard.height) { _, height in
                if height > 0, let focused {
                    withAnimation { scroller.scrollTo(focused, anchor: .center) }
                }
            }
        }
        .frame(width: width, height: screenH - headerBottom)
        .background(Palette.pageBG)
        .offset(y: headerBottom)
    }

    private func section<Content: View>(_ title: String, editing: Binding<Bool>? = nil,
                                        @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(alignment: .top) {
                CapText(title, .display, 18).foregroundStyle(Palette.textDefault)
                Spacer(minLength: 0)
                if let editing {
                    CapText(editing.wrappedValue ? "Done" : "Edit", .display, 18)
                        .foregroundStyle(Palette.metaInk)
                        .contentShape(Rectangle().inset(by: -16))
                        .onTapGesture { editing.wrappedValue.toggle() }
                }
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.cardBG, in: RoundedRectangle(cornerRadius: 8))
    }

    private var senderList: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(senders, id: \.self) { sender in
                HStack {
                    Text(sender)
                        .font(Typeface.display(14))
                        .foregroundStyle(Palette.textDefault)
                    Spacer(minLength: 0)
                    if editingSenders {
                        Image(systemName: "xmark")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Palette.destructive)
                            .contentShape(Rectangle().inset(by: -14))
                            .onTapGesture { senders.removeAll { $0 == sender } }
                    }
                }
            }
            InputField(prompt: "email address", text: $newSender) {
                let address = newSender.trimmingCharacters(in: .whitespaces)
                if address.contains("@"), !senders.contains(address) {
                    senders.append(address)
                    newSender = ""
                }
            }
            .keyboardType(.emailAddress)
            .textInputAutocapitalization(.never)
            .focused($focused, equals: "sender")
            .id("sender")
        }
    }

    private var traveler: some View {
        VStack(spacing: 4) {
            ForEach(Self.travelerFields, id: \.self) { field in
                if let value = saved[field] {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(field)
                                .font(Typeface.meta(10))
                                .foregroundStyle(Palette.metaInk)
                            Text(value)
                                .font(Typeface.display(14))
                                .foregroundStyle(Palette.textDefault)
                        }
                        Spacer(minLength: 0)
                        if editingTraveler {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.destructive)
                                .contentShape(Rectangle().inset(by: -14))
                                .onTapGesture { saved[field] = nil }
                        }
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 48)
                } else {
                    InputField(prompt: field,
                               text: Binding(get: { drafts[field] ?? "" },
                                             set: { drafts[field] = $0 })) {
                        let value = (drafts[field] ?? "").trimmingCharacters(in: .whitespaces)
                        if !value.isEmpty {
                            saved[field] = value
                            drafts[field] = nil
                        }
                    }
                    .focused($focused, equals: field)
                    .id(field)
                }
            }
        }
    }

    private var account: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Joined by hand: written as one string, the address turns into a link.
            (Text("You’re signed in as ")
             + Text(verbatim: "accountemail@email.com").foregroundColor(Palette.textDefault)
             + Text(" via Google."))
                .font(Typeface.display(16))
                .foregroundStyle(Palette.metaInk)
                .fixedSize(horizontal: false, vertical: true)
            // There is no sign-in to sign out of.
            ListRow(symbol: "xmark", label: "Sign out", ink: Palette.controlLine, isLast: true)
        }
    }
}
