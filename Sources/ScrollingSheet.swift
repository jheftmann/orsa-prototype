import SwiftUI

/// A sheet taller than the space under the header (Models: 975:25069 at rest,
/// 975:25639 scrolled). Scrolling carries it up until it fills the screen, where
/// the header sticks and the content runs under it.
struct ScrollingSheet<Content: View>: View {
    let title: String
    /// Where the sheet's top rests before any scrolling.
    let restTop: CGFloat
    let size: CGSize
    let keyboard: Keyboard
    /// The field being typed in, scrolled into view above the keyboard.
    var focused: String? = nil
    var onClose: () -> Void
    let content: Content

    @State private var scrolled: CGFloat = 0
    @State private var headerHeight: CGFloat = 72
    @State private var contentHeight: CGFloat = 0

    init(title: String, restTop: CGFloat, size: CGSize, keyboard: Keyboard,
         focused: String? = nil, onClose: @escaping () -> Void,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.restTop = restTop
        self.size = size
        self.keyboard = keyboard
        self.focused = focused
        self.onClose = onClose
        self.content = content()
    }

    /// The surface's top edge on screen.
    private var top: CGFloat { max(restTop - scrolled, 0) }
    /// Grows as the sheet nears the top, keeping the title out of the status bar.
    private var headerPadding: CGFloat { max(24, Screen.top + 8 - top) }
    /// Content that doesn't fit gets enough room to carry the sheet all the way
    /// up; content that does leaves it where it rests.
    private var surfaceHeight: CGFloat {
        let room = size.height - restTop
        return headerHeight + contentHeight > room ? size.height : room
    }

    var body: some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 0) {
                    // The dimmed page shows here; tapping it closes, as elsewhere.
                    Color.clear
                        .frame(height: restTop)
                        .contentShape(Rectangle())
                        .onTapGesture(perform: onClose)

                    VStack(spacing: 0) {
                        // Grows with the header, so nothing slides under it early.
                        Color.clear.frame(height: headerHeight + headerPadding - 24)
                        content
                            .padding(.horizontal, Layout.margin)
                            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: {
                                contentHeight = $0
                            }
                            .padding(.bottom, max(keyboard.height, Screen.bottom))
                    }
                    .frame(maxWidth: .infinity, minHeight: surfaceHeight, alignment: .top)
                    .background {
                        surface.fill(Palette.cardBG)
                            .padding(.bottom, -Layout.bounceRoom)
                    }
                }
            }
            .scrollClipDisabled()
            .scrollIndicators(.hidden)
            // The padding above handles the keyboard; letting the system avoid
            // it too shoves the whole page up.
            .ignoresSafeArea(.keyboard)
            .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, y in
                scrolled = y
            }
            // Pulling down from the top closes, like the shorter sheets.
            .onScrollPhaseChange { old, new, context in
                if old == .interacting, new != .interacting,
                   context.geometry.contentOffset.y < -80 {
                    onClose()
                }
            }
            .onChange(of: focused) { reveal(scroller) }
            // The room to scroll into only exists once the keyboard is up.
            .onChange(of: keyboard.height) { reveal(scroller) }
        }
        .overlay(alignment: .top) { header.offset(y: max(restTop - scrolled, 0)) }
        .frame(width: size.width, height: size.height, alignment: .top)
        .preference(key: SheetTopKey.self, value: top)
    }

    private var surface: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: Layout.sheetCorner,
                               topTrailingRadius: Layout.sheetCorner)
    }

    private var header: some View {
        SheetHeader(title: Text(title).foregroundColor(Palette.textDefault),
                    wraps: true, onClose: onClose)
            .padding(.horizontal, Layout.margin)
            .padding(.top, headerPadding)
            .padding(.bottom, 24)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
                // Only the resting height; the extra top padding overlaps content.
                if headerPadding == 24 { headerHeight = height }
            }
            .background(Palette.cardBG, in: surface)
            .overlay(alignment: .bottom) {
                Rectangle().fill(Palette.hairline).frame(height: 1)
                    .opacity(scrolled > 1 ? 1 : 0)
            }
    }

    private func reveal(_ scroller: ScrollViewProxy) {
        guard let focused, keyboard.height > 0 else { return }
        Task { @MainActor in
            withAnimation { scroller.scrollTo(focused, anchor: UnitPoint(x: 0.5, y: 0.3)) }
        }
    }
}
