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

            Text("System: stock iOS sheet with a grabber and detents. Apple owns the keyboard handling. The add button just gets covered.\n\nCustom: the add button travels onto the sheet and becomes its close control.")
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
        .presentationDetents([.height(Layout.sheetHeight)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Layout.cardCorner)
        // Keeps the page behind live and undimmed, matching the custom sheet.
        .presentationBackgroundInteraction(.enabled)
        .onAppear { focused = true }
    }
}
