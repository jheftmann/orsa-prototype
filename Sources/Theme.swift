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

    /// GT Standard Mono isn't in _assets/fonts (spec F9), so flight codes fall
    /// back to the system monospace until it is.
    static func code(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

extension Layout {
    static let margin: CGFloat = 16      // spec F1: home content is drawn at 15
    static let sheetCorner: CGFloat = 18
    static let cardRadius: CGFloat = 18  // trip cards
    static let tileRadius: CGFloat = 12  // booking cards, segment rows
    static let navHeight: CGFloat = 118  // c/nav, content bottom-anchored
    static let fabInset: CGFloat = 24
}
