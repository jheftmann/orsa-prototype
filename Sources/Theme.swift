import SwiftUI

// Design v2. Values come from docs/design-v2-spec.md, extracted from Figma
// section 793:38155. Raw hexes that aren't Figma variables are marked `raw:` —
// they're candidates for promotion to tokens once the design system settles.

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red:   Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue:  Double(hex & 0xff) / 255)
    }
}

enum Palette {
    // Tokens
    static let pageBG      = Color(hex: 0xf5f2ed)   // page/bg, also fill/subtle
    static let cardBG      = Color(hex: 0xffffff)   // card/bg
    static let textDefault = Color(hex: 0x000000)   // text/default
    static let textSubtle  = Color(hex: 0x3d3d3d)   // text/subtle
    static let textMuted   = Color(hex: 0x9f9f9f)   // text/muted
    static let soonSoon    = Color(hex: 0x45a13b)   // soonness/soon
    static let soonLater   = Color(hex: 0xbfc388)   // soonness/later
    static let confirmed   = Color(hex: 0x34d399)   // status/confirmed
    static let sheetOkay   = Color(hex: 0xbee695)   // sheet/okay/bg

    // raw: no token in the file yet
    static let planning     = Color(hex: 0xff6969)  // the red status dot
    static let flightCard   = Color(hex: 0x7e8743)  // booking card, flight
    static let hotelCard    = Color(hex: 0xffb852)  // booking card, hotel
    static let ghostBorder  = Color(hex: 0x1852c6)  // outlined booking card
    static let ghostPlus    = Color(hex: 0xc6c6c6)
    static let ghostPlusInk = Color(hex: 0xb8b8b8)
    static let ghostMeta    = Color(hex: 0xa8a8a8)
    static let cardMeta     = Color(hex: 0x575757)
    static let notifLabel   = Color(hex: 0x96ba3c)
    static let iconFlight   = Color(hex: 0x4733ff)
    static let iconHotel    = Color(hex: 0x681916)
    static let iconActivity = Color(hex: 0xbd3d6e)
    static let rowTitle     = Color(hex: 0x282828)
    static let rowSubHotel  = Color(hex: 0xb0b0b0)
    static let code         = Color(hex: 0xb5b5b5)
    static let metaDim      = Color(hex: 0xb6b6b6)
    static let backLink     = Color(hex: 0xc8c8c8)
    static let iconStroke   = Color(hex: 0x595959)
    static let filterInk    = Color(hex: 0x414141)
    static let divider      = Color(hex: 0xd0d0d0)
    static let hairline     = Color(hex: 0xe2e2e2)  // sheet rows and buttons
    static let controlLine  = Color(hex: 0xc4c4c4)  // unselected row, close ring
    static let destructive  = Color(hex: 0xf87171)
    static let changed      = Color(hex: 0xfb923c)  // edited value, status pill
    static let metaInk      = Color(hex: 0x8e8e8e)
    static let added        = Color(hex: 0x00a749)  // the "Added!" pill
    static let info         = Color(hex: 0x3b82f6)
    static let hintInk      = Color(hex: 0xaeaeae)  // empty states
}

enum Typeface {
    // PostScript names, read from the files' name tables — they do not match
    // the filenames (Greed carries a -TRIAL suffix).
    static let display = "GreedNarrow-Bold-TRIAL"
    static let meta    = "GTMechanikSemi-Medium"

    /// Greed Narrow Bold. `lh` is Figma's line-height percentage.
    static func display(_ size: CGFloat, lh: CGFloat = 0.95) -> Font {
        .custom(display, fixedSize: size)
    }

    /// GT Mechanik Semi Medium — all the small meta labels.
    static func meta(_ size: CGFloat) -> Font {
        .custom(meta, fixedSize: size)
    }

    /// Flight codes and anything else the design sets in a mono face use
    /// GT Mechanik Semi, not a system monospace (spec F9 resolved: Jacob
    /// confirmed all monospace is Mechanik Semi).
    static func code(_ size: CGFloat) -> Font { meta(size) }
}

extension Layout {
    static let margin: CGFloat = 16      // spec F1: home content is drawn at 15
    static let sheetCorner: CGFloat = 18
    static let cardRadius: CGFloat = 18  // trip cards
    static let tileRadius: CGFloat = 12  // booking cards, segment rows
    static let navHeight: CGFloat = 118  // c/nav, content bottom-anchored
    static let fabInset: CGFloat = 24
    /// Figma's background blur of 4 is about half that as a SwiftUI radius.
    static let scrimBlur: CGFloat = 2
    static let toastWidth: CGFloat = 140
}

extension Typeface {
    /// Figma trims every text box to cap height (spec §0.1), so a node's `y` is
    /// the top of the capitals, not the top of the text frame. SwiftUI lays out
    /// by frame, so shift by the gap between ascent and cap height.
    ///   Greed Narrow Bold:      ascent .898, cap .698  -> .200 em
    ///   GT Mechanik Semi Medium: ascent 1.028, cap .705 -> .323 em
    static func capInset(_ size: CGFloat, meta: Bool = false) -> CGFloat {
        (meta ? 0.323 : 0.200) * size
    }
}

/// Design y-positions, measured from the top of the screen in the Figma
/// artboard, which assumes a 62pt top safe area. Expressed as offsets from the
/// real safe-area top so they survive a different device.
enum DesignY {
    static let safeTopInDesign: CGFloat = 62

    static func fromTop(_ pageY: CGFloat) -> CGFloat {
        Screen.top + (pageY - safeTopInDesign)
    }

    /// Cap-top of a text node at `pageY`, converted to a SwiftUI frame offset.
    static func capTop(_ pageY: CGFloat, _ size: CGFloat, meta: Bool = false) -> CGFloat {
        fromTop(pageY) - Typeface.capInset(size, meta: meta)
    }
}

extension Typeface {
    /// Cap height as a fraction of the point size, read from the fonts' OS/2
    /// tables (`capHeight` / `unitsPerEm`).
    static func capHeight(_ size: CGFloat, meta: Bool = false) -> CGFloat {
        (meta ? 0.705 : 0.698) * size
    }
}

/// Text trimmed to its cap box, the way Figma measures a text node.
///
/// SwiftUI lays `Text` out by its full line box — 1.088 em for Greed Narrow
/// Bold, 1.324 em for GT Mechanik Semi — while every box in the design is
/// trimmed to cap height (.698 and .705 em). Stacking raw `Text` therefore
/// lays out much taller than drawn: the segment rows measured 69pt on device
/// against a spec of 54. `DesignY.capTop` already solves this for absolutely
/// positioned nodes; this is the same correction for text inside a stack.
///
/// The frame is the cap box, so spacing between these reads as the design's
/// gaps. Ascenders and descenders still draw — they just stop pushing layout.
struct CapText: View {
    enum Face { case display, meta }

    let string: String
    let face: Face
    let size: CGFloat

    init(_ string: String, _ face: Face, _ size: CGFloat) {
        self.string = string
        self.face = face
        self.size = size
    }

    private var isMeta: Bool { face == .meta }

    var body: some View {
        Text(string)
            .font(isMeta ? Typeface.meta(size) : Typeface.display(size))
            .fixedSize(horizontal: false, vertical: true)
            // Layout keeps the text's natural size; this only shifts the
            // glyphs, so the cap-top lands on the frame's top edge.
            .offset(y: -Typeface.capInset(size, meta: isMeta))
            .frame(height: Typeface.capHeight(size, meta: isMeta), alignment: .top)
    }
}
