import SwiftUI

/// Mostly empty, as drawn. It exists to study the horizontal change-of-view
/// transition — and now to host the sheet-implementation switch, so the two
/// approaches can be compared on the same build.
struct SettingsView: View {
    @Bindable var nav: Nav
    let width: CGFloat
    let screenH: CGFloat
    let headerBottom: CGFloat

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Use system sheet", isOn: $nav.useSystemSheet)
                .font(.system(size: 15))

            Text("Custom is what we're using. System sheets can't do full-bleed, an undimmed page, even gutters, or the add button travelling onto the sheet — measured on iOS 26.5. Kept here so the comparison stays reproducible.")
                .font(.system(size: 13))
                .foregroundStyle(.black.opacity(0.5))
        }
        .padding(.horizontal, Layout.gutter)
        .padding(.top, 24)
        .frame(width: width, height: screenH - headerBottom, alignment: .topLeading)
        .background(Color.white)
        .offset(y: headerBottom)
    }
}

/// The stock path. Everything that made the custom sheet hard — keyboard
/// tracking, the hosting-controller shift, dismiss gestures — is handled by the
/// system here.
struct SystemAddSheet: View {
    let placeholder: String
    /// The system extends the sheet background down behind the keyboard so no
    /// gap can appear, so floating the card has to clear that full height.
    let keyboardHeight: CGFloat
    @Binding var text: String
    var onDismiss: () -> Void

    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            TextField(placeholder, text: $text)
                .font(.system(size: 15))
                .focused($focused)
                .submitLabel(.done)
                .onSubmit(onDismiss)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.gutter)
        .padding(.top, 28)
        // Deliberately NOT trying to float this above the keyboard. Measured on
        // iOS 26.5: the system insets the sheet 8pt at the sides but keeps its
        // own background behind any custom one, extending it under the keyboard.
        // Shortening a custom background just reveals Apple's underneath — the
        // gap stayed at ~0.5pt across three different approaches. An even gutter
        // all round is only achievable with the custom sheet.
        .presentationCornerRadius(Layout.cardCorner)
        .presentationDetents([.height(Layout.sheetHeight)])
        .presentationDragIndicator(.visible)
        // Keeps the page behind live and undimmed, matching the custom sheet.
        .presentationBackgroundInteraction(.enabled)
        .onAppear { focused = true }
    }
}
