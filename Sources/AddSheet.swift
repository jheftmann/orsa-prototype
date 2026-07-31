import SwiftUI

/// The create sheet. Rides directly on top of the keyboard, leaving the page
/// above visible and undimmed. The add button is drawn by RootView rather than
/// here, so it can travel continuously between the screen corner and this
/// sheet's top-right.
struct AddSheet: View {
    let placeholder: String
    let width: CGFloat
    /// Includes the keyboard's height so the sheet continues *behind* the
    /// keyboard — no seam can open up between them.
    let height: CGFloat
    @Binding var text: String
    var isFocused: FocusState<Bool>.Binding
    var onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Clears the add button, which sits at the top-right.
            Color.clear
                .frame(height: Layout.sheetButtonInset + Layout.addButton)

            TextField(placeholder, text: $text)
                .font(.system(size: 15))
                .textFieldStyle(.plain)
                .focused(isFocused)
                .submitLabel(.done)
                .onSubmit(onDismiss)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, Layout.gutter)
        .frame(width: width, height: height, alignment: .topLeading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: Layout.cardCorner,
                                   topTrailingRadius: Layout.cardCorner)
                .fill(.white)
                .stroke(.black.opacity(0.10))
        )
        .shadow(color: .black.opacity(0.08), radius: 12, y: -2)
        .contentShape(Rectangle())
        .gesture(
            DragGesture()
                .onEnded { value in
                    if value.translation.height > 60 { onDismiss() }
                }
        )
    }
}
