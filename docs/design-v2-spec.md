# Design v2 spec: Home + Trip detail

Source: Figma file `bArzY9vH53WTqJ1iu1g1VA`, section `793:38155` "design v2 / mobile prototype".
Artboards (`screen` instances, 436x904 incl. device bezel, hidden `iPhone` layer ignored):

| Screen | Node | Page (`page` slot) |
|---|---|---|
| Home | `793:37872` | `I793:37872;776:24510`, 402x872, fill `#f5f2ed` |
| Trip detail | `793:37914` | `I793:37914;776:24510`, 402x872, fill `#f5f2ed` |

All coordinates below are in pt, relative to the 402x872 `page` (origin top-left) unless stated "rel." (relative to the named parent).
Extracted via Figma Plugin API (read-only) plus `get_design_context`. Reference screenshots were saved by the tool at
`/Users/studio/.claude/projects/-Users-studio-Dev-orsa/e2a82e7d-ca96-4687-9ff7-d3126040ad16/tool-results/` (`...blob-1792293355890-6xri76.png` home, `...blob-1792293362147-z5jlgs.png` detail).

---

## 0. Read this first: how to interpret the numbers

### 0.1 Text boxes are cap-height trimmed
Every text node uses `text-box-trim: trim-both; text-box-edge: cap alphabetic`. So a text node's Figma `y` is the **top of the capital letters**, and `y + height` is the **baseline** of the last line (single-line case: `height` is the cap height). They are NOT normal line boxes. In SwiftUI, position by baseline (or convert): 

- Greed Narrow-TRIAL Bold: cap height = 0.698 em, ascent 0.898, descent 0.190 (measured with CoreText).
- GT Mechanik Semi Medium: cap height = 0.705 em, ascent 1.028, descent 0.296.
- Cap height by size (what Figma reports as node height): 28pt -> 20, 20pt -> 14, 18pt -> 13, 16pt -> 11, 14pt -> 10, 12pt -> 8, 10pt -> 7.
- For multi-line text, Figma `lh` (line-height %) is the baseline-to-baseline distance (e.g. 28pt * 108% = 30.24). Total trimmed height = cap + (lines-1) * lineHeight (e.g. trip-card title: 19.5 + 30.24 = ~50).
- "lh: auto" = font's natural line height (only matters for multi-line; all "auto" texts here are single-line).

### 0.2 Fonts (PostScript names verified from files in `/Users/studio/Dev/orsa/_assets/fonts`)
| Role | Figma family/style | File | PostScript name |
|---|---|---|---|
| default / sans | `Greed Narrow-TRIAL` Bold | `GreedNarrow-Bold-TRIAL.otf` | `GreedNarrow-Bold-TRIAL` |
| meta | `GT Mechanik Semi` Medium | `GTMechanikSemi-Medium 2.otf` | `GTMechanikSemi-Medium` |
| flight code | `GT Standard Mono` Medium | **NOT in `_assets/fonts`** | unknown |
| filter chevron glyph | `GT Standard` S Black, U+F282 | **NOT in `_assets/fonts`** | unknown |

Some Greed Narrow texts carry OpenType feature `ss07` (stylistic set 7) in the Figma code output: timeline-segment titles, trip-card big sentence, back link, "Oaxaca Trip" title, filter tag labels. Likely a cosmetic alternate; apply via `UIFontDescriptor` feature settings (type 35 / selector for ss07) only if the visual diff matters, otherwise ignore.

Letter-spacing: "2%" = 0.02 em (14pt -> 0.28pt). Used on 14pt texts only (trip-card date line, detail meta block, filter tag labels). Everything else 0.

### 0.3 Colours: tokens vs hard-coded
Token-bound in Figma: `page/bg #f5f2ed`, `card/bg #fff`, `fill/subtle #f5f2ed`, `text/default #000`, `text/subtle #3d3d3d`, `text/muted #9f9f9f`, `soonness/soon #45a13b`, `soonness/later #bfc388`, `status/confirmed #34d399`, `sheet/okay/bg #bee695`, `sheet/corner 18`, `layout/grid/gutter 16`, `size/space/base 8`, `size/space/2xl 24`.
Everything else in this doc is a **raw hex** in the design (not a variable); see section 6 for the list.

### 0.4 Device chrome
The `page` slot is the full 402x872 screen. The status bar (9:41, island) is part of the hidden `iPhone` frame, not the page. Nav content is placed assuming ~62pt top safe area (nav bottom edge at y=106; see 1.1). Home indicator zone: bottom 34pt; FAB sits 24pt above page bottom.

---

## 1. HOME (`793:37872`)

Vertical rhythm (page y, cap-top for texts): nav content bottom 106 | "Unassigned bookings" cap-top 136 | segment strip 160-270 | "Upcoming trips" cap-top 310 | trip card 1: 335-495 | trip card 2: 500-660 | FAB 800-848.

Horizontal: nav content inset 16 (x=16..386). Everything below nav uses **x=15** and right edge **387** (15pt margins, not the 16 token). See flag F1.

### 1.1 `c/nav` (`793:37858` > `./nav` `776:24264`)
- Frame 402x118 at (0,0), no fill (page bg shows). Auto-layout vertical, padding L16 R16 B12 T0, content anchored to bottom. Content slot `776:24261`: 370x32 at (16,74), horizontal, space-between, centre-aligned. (The Figma gap value 283 is just the computed spacing; treat as space-between.)
- **"Orsa" wordmark** (`776:24258`): text rel. (0,6), cap box 55x20 -> cap-top page y=80, baseline y=100. Greed Narrow Bold **28pt**, lh 95%, ls 0, `#000000` (`text/default`).
- **Avatar** (`asset / user` `776:24259`): 32x32 circle (r=999) at rel. (338,0) = page x 354..386, y 74..106. Image fill (layer `Gigi` `11:677`, crop-fill: crop transform `[[0.591,0,0.318],[0,0.443,0.117]]`; i.e. the photo is zoomed ~1.7x and shifted; the exporting agent should export the already-cropped 32pt circle). No border, no shadow.

### 1.2 Section headers
| Text | Node | cap-top (x,y) | cap box | Font | Colour |
|---|---|---|---|---|---|
| "Unassigned bookings" | `793:37856` | (15,136) | 155x13 | Greed Narrow Bold **18pt**, lh 95% | `#000000` |
| "All →" (1st) | `793:37824` | (356,138) right edge 387 | 31x11 | Greed Narrow Bold **16pt**, lh 95% | `#9f9f9f` (`text/muted`) |
| "Upcoming trips" | `793:37855` | (15,310) | 112x13 | Greed Narrow Bold 18pt, lh 95% | `#000000` |
| "All →" (2nd) | `793:37857` | (356,309) right edge 387 | 31x11 | Greed Narrow Bold 16pt | `#9f9f9f` |

Baselines: header 1 = 149, "All" 1 = 149 (aligned). Header 2 = 323, "All" 2 = 320 (3pt off; see F6). Recommended: baseline-align both pairs. "All →" is plain text (arrow glyph U+2192 inside the string), no icon, no underline. Right edge of the link = 387 (15pt margin).

### 1.3 `atom / timeline segment` (horizontally scrolling strip)
Three cards, each **182x110**, radius **12**, clip content, y=160..270. x = 15, 201, 387 (gap **4**; scroll content leading inset 15; the 3rd card runs off the right edge, clipped at 402, which signals scrolling). No shadow.

Shared internal layout (rel. to card): type row top-left at (12,12); circular "+" button top-right at (134,12) size 36 (12pt from right and top); title bottom-left, bottom edge (baseline) 12 above card bottom (baseline at rel. y=98), left 12, max width 158, wraps to 2 lines; optional meta text above the title.

| Variant | Node | Fill | Border | Title colour | Type label + icon colour | Meta text colour | "+" button border / plus lines |
|---|---|---|---|---|---|---|---|
| 1. Flight | `793:37825` | **`#7e8743`** (olive) | none | `#3d3d3d` | `#3d3d3d` | `#575757` | 1pt `#3d3d3d` / lines `#3d3d3d` 1pt |
| 2. Hotel | `793:37835` | **`#ffb852`** (orange) | none | `#3d3d3d` | `#3d3d3d` | `#575757` | 1pt `#3d3d3d` / `#3d3d3d` |
| 3. Hotel, outlined (unassigned / ghost state) | `793:37845` | **no fill** (transparent, page bg shows) | 1pt inside, `#1852c6` (blue) | `#000000` (`text/default`) | `#1852c6` | `#a8a8a8` | 1pt `#c6c6c6` / lines `#b8b8b8` |

Note variant 3 children are offset by 11 instead of 12 because the 1pt border is inside the 12pt padding; in SwiftUI use `strokeBorder` + 12pt padding and the positions match variants 1-2.

**Type-label row** (`Frame 42` `793:37827` flight / `Frame 43` `793:37837`,`793:37847` hotel): horizontal, gap **6**, centre aligned, at rel. (12,12).
- Icon: flight = `travel` vector 14.58x14.58; hotel = `hotel` (bed) vector 18x12. Icon fill = label colour.
- Label: GT Mechanik Semi Medium **10pt**, **UPPERCASE** (source strings are "Flight"/"Hotel", textCase UPPER), lh auto, ls 0. Cap box 33x7 / 31x7.
- Row box: flight 53.6x14.6, hotel 55x12. Label sits vertically centred on the icon.

**"+" button** (`button`, `793:37830`/`37840`/`37850`): 36x36 circle, **no fill**, 1pt stroke (inside), padding 8; glyph `Group 1` = 12x12 plus made of two 1pt lines (12pt long, centred) in the stroke colour. Tappable (add to trip).

**Title**: Greed Narrow Bold **18pt**, lh **105%** (18.9pt), `ss07`, bottom-anchored at rel. baseline y=98, width 158 (wrap). Card 1 "LAX -OAX" single line (cap-top rel. y=85). Cards 2/3 "Tokyu Stay Shibuya Ebusu" wraps to 2 lines ("Tokyu Stay Shibuya" / "Ebusu"), cap-top rel. y=66, box 158x32.

**Meta text**: GT Mechanik Semi Medium **10pt**, lh **110%** (11pt), colour per table, left 12, sits above the title.
- Card 1: two lines "Round trip" / "Sep 3-Oct 12", box 63x18 at rel. y 56..74 (baseline of last line y=74). Title cap-top 85, so gap from meta baseline to title cap-top = 11.
- Cards 2/3: one line "Sep 3-Oct 12" at rel. y 49..56 (baseline 56). Title cap-top 66, gap 10. (Treat as bottom-aligned VStack: title, spacing ~10-11, meta.)

Plain text rendering of the screenshot: card 1 shows "Round trip / Sep 3-Oct 12 / LAX -OAX"; card 2 shows "Sep 3-Oct 12 / Tokyu Stay Shibuya Ebusu".

### 1.4 `atom / trip card` (x2)
Card: **372x160**, radius **18**, fill `#ffffff` (`card/bg`), clip content, **drop shadow** colour `#000000` @ 10%, offset (0,0), Figma blur 8 (SwiftUI `.shadow(color: .black.opacity(0.1), radius: 4)`; SwiftUI radius is ~half of Figma blur), spread 0. Positions: card 1 at (15,335) `793:37859`, card 2 at (15,500) `793:37865` (gap 5 between cards).

Contents (rel. to card):
1. **Date line**: cap-top (13,13), box 346x10. Greed Narrow Bold **14pt**, lh 95%, ls **2% (0.28pt)**, `#9f9f9f` (`text/muted`). Strings "Aug 3-21" / "Sep 3-Oct 12".
2. **Big sentence**: left 13, width **320** (319 on card 2), **bottom-anchored: last-line baseline at rel. y=147** (13pt above card bottom). Greed Narrow Bold **28pt**, lh **108%** (30.24pt), ls 0, `ss07`. Cap-top of line 1 at rel. y=97 (box 50 tall = 2 lines). Rendered wrapping (confirmed in screenshot): card 1 "Your Oaxaca Trip is coming / up in 13 days"; card 2 "Your Indonesia & Japan trip / is coming up in 43 days".

**Run colours (every run is the same font: Greed Narrow Bold 28pt. There is NO weight change.)**

| Run | Card 1 | Card 2 |
|---|---|---|
| "Your" | `#9f9f9f` muted | `#9f9f9f` |
| " Oaxaca Trip " / " Indonesia & Japan " (trip name, with surrounding spaces) | **`#3d3d3d`** (`text/subtle`) | `#3d3d3d` |
| "is coming up in" / "trip is coming up in" | `#9f9f9f` | `#9f9f9f` |
| " " (space before days) | `#3d3d3d` | `#3d3d3d` |
| days count "13 days" / "43 days" | **`#45a13b`** (`soonness/soon`) | **`#bfc388`** (`soonness/later`) |

So: trip name = dark (text/subtle, NOT black and NOT heavier), the lead-in/lead-out phrases = muted grey, trailing "N days" = soonness token (soon = vivid green when sooner; later = pale olive). The token is chosen by how soon the trip is (13 days -> soon, 43 days -> later). Threshold unknown (see F4).
Note card-2 phrase differs: "Your {name} **trip** is coming up in" vs card-1 "Your {name} is coming up in" (the word "Trip" is part of the name "Oaxaca Trip", while "Indonesia & Japan" has "trip" in the lead-out). Treat name and phrase as data, not template.

3. **Event row** (`Frame 35`, calendar glyph `event` 12x14 `#a6d40d` + "13 days" GT Mechanik Semi Medium 10pt `#a6d40d`, gap 6) is at rel. y=200, i.e. **below the 160pt card bottom, clipped and invisible**. Do NOT render (see F5).

### 1.5 `c/buttons` FAB (`793:37871`, variant size=minimized/state=default)
- 48x48 at (330,800) = 24pt from right edge (402-378) and 24pt from bottom (872-848). Black circle `#000000`, no shadow, no border. Padding 16/8 (irrelevant at this size).
- Glyph: "+" 10x10 centred (rel. (19,19)), two **2pt** lines `#ffffff`, 10pt long. Button/icon only (no label).

---

## 2. TRIP DETAIL (`793:37914`)

Stack, back to front (all full-width 402, children of page): `c/nav` and `Frame 46` (no fill, sit on page bg) -> `c/sheets/notification` -> `c/sheets/map` -> `c/sheets/itinerary` (frontmost). FAB lives inside the itinerary sheet.

### 2.1 `c/nav` (`793:37913` > `./nav` `776:24269`)
402x118 at (0,0), padding L16 R16 B12, content bottom-anchored. Content slot `776:24261`: 370x42 at (16,64), horizontal space-between, centre-aligned (slot bottom = 106).
- **Left column** (`Frame 20`, width 246.5, vertical stack, gap **12**):
  - **"← All trips"** (`793:37903`): cap-top (16,64), cap box 56x10. Greed Narrow Bold **14pt**, lh 95%, ls 0, `ss07`, **`#c8c8c8`** (very light grey). The arrow is a text glyph "←" in the same string. Back action.
  - **Title "Oaxaca Trip"** (`793:37911`): cap-top (16,86), cap box 133x20, baseline y=106. Greed Narrow Bold **28pt**, lh 95%, `ss07`, `#000000` (`text/default`).
  - Hidden siblings (do not render): leading `Icon` (793:37899), separator "/" (793:37904), breadcrumb "current" (793:37905), `Frame 48`, small "back" (793:37910).
- **Right**: `Icon` settings (gear) 16x16 at rel. (354,13) in slot = page (370,77)..(386,93), vertically centred in the 42pt slot. Stroke `#595959` 1.6pt, 16pt grid (vector 14.67 square inset 0.67).

### 2.2 Meta block (`Frame 46` `793:37888`)
Frame 372x28 at (16,120). Horizontal auto-layout, gap **12**, centre aligned.
- **Left `content`** (316x28, vertical, gap **8**):
  - Line 1 "**Huatulco**" (`793:37890`, layer name "Huatulco and Zihuatanejo" is stale): cap box 54x10 at (16,120). Greed Narrow Bold **14pt**, ls 2% (0.28pt), lh auto, **`#282828`**.
  - Line 2 `793:37891`: cap-top rel. y=18 (page y=138), box 137x10. One text run set: `"April 21-May 2   "` (note **three spaces**) in Greed Narrow Bold 14pt `#282828`, then `"12 days"` Greed Narrow Bold 14pt **`#b6b6b6`**. ls 2% on both. Hidden sibling `component / status` (793:37892) - do not render.
- **Right icon row** (`Frame 47` `793:37893`): 44x16 at rel. (328,6) = page x 344..388 (right edge 388, 4pt past the 384 grid edge... see F7), y 126..142; horizontal, gap **12**, centre aligned. Visible: `Icon` Calendar (`793:37894`, inner `Calendar` `68:247`) at rel. x=0, `Icon` Share (`793:37895`, inner `Share` `68:769`) at rel. x=28 (16+12). Third icon (`793:37896`) is hidden. Both: 16x16, stroke `#595959` 1.6pt, no fill. Calendar glyph 12x13.33 at (2,1.33); Share glyph 10.67x13.33 at (2.67,1.33).

### 2.3 Sheets (stacked bottom sheets, all full width 402, **top corners 18** [18,18,0,0] = `sheet/corner`, bottom square, no shadow, no border)
| Sheet | Node | y | h | bottom | Fill | Internal padding |
|---|---|---|---|---|---|---|
| `c/sheets/notification` (state=okay, type=notification) | `793:37874` > `./sheet` | **184** | **300** | 484 (hidden behind map) | `#bee695` (`sheet/okay/bg`) | 16 all, gap 16 |
| `c/sheets/map` | `793:37875` > `./sheet` | **220** | **652** | 872 | **image fill** (map bitmap, scale mode FILL, 402x652, image hash `703ae3f11256641a7007dfba4f59e2444eb553d4`) | 16 all, gap 16, empty `content` slot 370x620 |
| `c/sheets/itinerary` | `793:37887` | **256** | **616** | 872 | `#f5f2ed` (`fill/subtle`) | none (children full-bleed) |

Confirmed: step between consecutive sheet tops = 36pt (184->220->256), so a **36pt sliver** of the notification sheet (y 184-220) and of the map (y 220-256) is visible above the next sheet. Corner radius 18 for all three. Sheets are fixed in this design (no snap points specified).

- **Notification sliver content**: `c/status` (`793:37874;...;776:26473`) at sheet-rel. (28,28) (sheet padding 16 + slot offset 12) = page (28,212), visible within the 36pt sliver (8pt tall element at y 212..220, flush with the map sheet top). Contents: red dot ellipse 6x6 `#ff6969` (state=planning, `./status indicator` `781:27777`) at rel. y=1, gap **4**, label "Notifications" GT Mechanik Semi Medium **12pt**, lh auto, **`#96ba3c`**, cap box 77x8. (The label text colour is olive-green on the light-green sheet; the dot is red.) The label bottom (y=220) lands exactly on the map-sheet top edge; it reads fine in the screenshot. The full 300pt notification panel (rest of the content) is empty in this design.
- **Map sliver**: shows the map image's top 36pt (street labels "Copalita", "Sulfato", "Mira León" etc. visible in the screenshot). The map is a static raster in the design; use MapKit or an exported image.

### 2.4 `c/filter bar` (`793:35310`, inside itinerary sheet)
402x66 at sheet-rel. (0,0). Padding 16 all, horizontal gap **12**, items top-aligned. Fill: none (sheet fill shows). **Bottom border 1pt `#d0d0d0`** (bottom edge only, full width).

Three pills (`component / tag`, 34 tall, radius **8**, fill `#ffffff`), at sheet-rel. y=16:
| Pill | Node | x | w |
|---|---|---|---|
| Type | `793:28637` | 16 | 65 |
| Status | `793:28638` | 93 | 76 |
| Traveler | `793:28639` | 181 | 85 |
Inner (`atom / tag` > `inner`): horizontal, gap **4**, padding **12** all, min width 48, centred. Label: Greed Narrow Bold **14pt**, lh 95%, ls 2% (0.28pt), `ss07`, **`#414141`**. Trailing chevron: text glyph U+F282 in `GT Standard` S Black 9pt `#414141`, in an 8x7 box (bottom-right aligned, glyph box 8x6 at y=1) = a small down-chevron. Substitute an SF Symbol/vector chevron-down (~8x5) if the font is unavailable. Pills are menu/filter buttons (no selected state shown).

### 2.5 Itinerary list (`content` slot `793:35294`)
Slot: 402x550 at sheet-rel. (0,66), clip, vertical, **gap 2** between rows, horizontal padding 16 (rows are 370 wide at x=16). Scrolls. FAB overlays at bottom-right. Row positions (content-rel. y): date 0, seg 42, seg 98, seg 154, date 196, seg 238, date 294, seg 336, seg 392, seg 448. (Sheet-rel. y = +66, page y = +322.)

#### `c/date` day header (370x40)
`./date`: vertical, padding **T24 R12 B8 L12** (`size/space/2xl` top, `size/space/base` bottom). Inner is a 3-column grid, col widths **[14 | flexible | fit]**, column gap **12**, text top-aligned. All text Greed Narrow Bold **12pt**, lh auto, ls 0, `#000000` (`text/default`), cap height 8 (so row = 24 + 8 + 8 = 40).
- Col 1: day number ("1"), centred in the 14pt column.
- Col 2: weekday + date ("Monday, April 21"), left-aligned, starts at inner x=26.
- Col 3: location, **right-aligned** to the inner right edge (col fits content; result is right-aligned at x=370-12=358 within row).
Absolute: number col x=28..42, date text x=54, location right edge x=374 (page).

#### `c/segments` row (`./segment`)
Card: **370 wide, radius 12, fill `#ffffff`, clip, no shadow, no border**, padding **12** all. Height **54** with subtitle, **40** without (12 + 16 + 12). Inner grid `layout`: 3 columns **[18 | 1fr | fit]**, column gap **8**, one row:
- **Col 1 (icon, 16pt tall)**: `./category icons` at col start. Icon art by type (see section 5): flight `#4733ff`, hotel `#681916`, activity `#bd3d6e`. Icon box 16 (flight), 24x16 (hotel: glyph 16x11 inset (4,2)), 14x13.33 (activity). Column text start is x=26 within the card inner (18 + 8).
- **Col 2 (text, vertically centred, vertical stack gap 8)**:
  - Title line (horizontal, gap **8**, **baseline-aligned**): Title = Greed Narrow Bold **20pt**, lh 95%, cap height 14; optional Code = **GT Standard Mono Medium 12pt**, lh auto, `#b5b5b5` (grey) e.g. "AA2656", baseline-aligned to the title.
  - Subtitle (optional): GT Mechanik Semi Medium **12pt**, lh auto, cap 8, full-width, colour `#9f9f9f` (`text/muted`) or `#b0b0b0` (hotel rows).
  - Text block height: 14 (title) + 8 + 8 (subtitle) = 30 -> card 54. Without subtitle, text block 14 -> card 40 (layout height 16 = icon height, text offset y=1).
- **Col 3 (status dot)**: 6x6 ellipse, **right edge at inner right (x=346 of 346, i.e. 12pt from card edge)**, vertically centred on the layout row (rel. y=12 in 54pt card, y=5 in the 40pt card).

##### The 10 rows (verbatim, in order)
| # | Content y | Node | Kind | Icon (colour) | Title (font colour) | Code | Subtitle (colour) | Dot |
|---|---|---|---|---|---|---|---|---|
| D1 | 0 | `793:37877` | date | | "1" / "Monday, April 21" / "Los Angeles/Oaxaca" | | | |
| S1 | 42 | `793:37878` | flight | travel `#4733ff` | "LAX-OAX" (`#000000`) | "AA2656" `#b5b5b5` | "Departure at 12:21" (`#9f9f9f`) | **red `#ff6969`** (planning) |
| S2 | 98 | `793:37879` | hotel | hotel `#681916` | "Check in: Casa Wabi" (`#282828`) | | "Check out at 11:00" (`#b0b0b0`) | **red** |
| S3 | 154 | `793:37880` | (labelled "Hotel shuttle", 40 tall) | travel `#4733ff` | "Hotel shuttle" (`#282828`) | | none | **red** |
| D2 | 196 | `793:37881` | date | | "2" / "Tuesday, April 22" / "Oaxaca" | | | |
| S4 | 238 | `793:37882` | activity | activity cup `#bd3d6e` stroke | "Anthropology Museum" (`#282828`) | "AA2656" `#b5b5b5` | "3 Avenida Chapultepec" (`#9f9f9f`) | **red** |
| D3 | 294 | `793:37883` | date | | "3" / "Wednesday, April 23" / "Oaxaca/Los Angeles" | | | |
| S5 | 336 | `793:37884` | hotel | hotel `#681916` | "Check out: Casa Wabi" (`#282828`) | | "Check out at 11:00" (`#b0b0b0`) | **green `#34d399`** (confirmed, `status/confirmed`) |
| S6 | 392 | `793:37885` | flight | travel `#4733ff` | "OAX-LAX" (`#282828`) | "AA2656" `#b5b5b5` | "Departure at 12:21" (`#9f9f9f`) | **green** |
| S7 | 448 | `793:37886` | (labelled "Ride with Blanca", 40 tall) | travel `#4733ff` | "Ride with Blanca" (`#000000`) | | none | **red** |

Dot colour set: **red `#ff6969`** = `./status indicator` `state=planning` (main `781:27777`) used on S1, S2, S3, S4, S7 (and the notification sheet); **green `#34d399`** = `state=confirmed` (main `793:27990`) used on S5, S6. Day 3 therefore has two confirmed rows (S5, S6) then one planning row (S7).

### 2.6 FAB inside itinerary sheet (`793:35553`)
Same as home FAB: 48x48 black circle, 2pt white "+" 10x10, at sheet-rel. (330,544) = page (330,800), 24pt from the right and bottom of the screen. It floats over the list: the last row (S7, page y 770-810, x 16-386) is partly covered at the bottom-right (FAB y 800-848); S7's status dot (page ~x 368-374, y 787-793) stays above it.

---

## 3. Placeholder copy (verbatim; use as mock data)

### Home
- Wordmark: `Orsa`
- Section headers: `Unassigned bookings`, `Upcoming trips`; links: `All →` (both)
- Timeline segments:
  1. type `Flight`, title `LAX -OAX` (note the stray space before the hyphen, as drawn), meta `Round trip` + newline + `Sep 3-Oct 12`
  2. type `Hotel`, title `Tokyu Stay Shibuya Ebusu`, meta `Sep 3-Oct 12`
  3. type `Hotel` (outlined variant), title `Tokyu Stay Shibuya Ebusu`, meta `Sep 3-Oct 12`
- Trip cards:
  1. date `Aug 3-21`; sentence `Your Oaxaca Trip is coming up in 13 days` (name run = `Oaxaca Trip`; days run = `13 days`)
  2. date `Sep 3-Oct 12`; sentence `Your Indonesia & Japan trip is coming up in 43 days` (name run = `Indonesia & Japan`; days run = `43 days`)
  - Clipped/invisible event row text: `13 days` (both cards)

### Trip detail
- Back: `← All trips`; title: `Oaxaca Trip`
- Meta: `Huatulco` (layer name: "Huatulco and Zihuatanejo"); `April 21-May 2` + 3 spaces + `12 days`
- Notification sheet label: `Notifications`
- Filter pills: `Type`, `Status`, `Traveler`
- Day headers: (`1`, `Monday, April 21`, `Los Angeles/Oaxaca`), (`2`, `Tuesday, April 22`, `Oaxaca`), (`3`, `Wednesday, April 23`, `Oaxaca/Los Angeles`)
- Segments (title / code / subtitle): `LAX-OAX` / `AA2656` / `Departure at 12:21`; `Check in: Casa Wabi` / - / `Check out at 11:00`; `Hotel shuttle` / - / -; `Anthropology Museum` / `AA2656` / `3 Avenida Chapultepec`; `Check out: Casa Wabi` / - / `Check out at 11:00`; `OAX-LAX` / `AA2656` / `Departure at 12:21`; `Ride with Blanca` / - / -

---

## 4. Layer-name / data-binding hints
Segment text layers are named after the component defaults ("LAX-OAX", "AA2656", "Departure at 12:21"), not the actual copy, and date layers are named "Tuesday, April 21"/"Oaxaca". Trust `characters` (above), not layer names.

---

## 5. Icon inventory (export separately; another agent is exporting)

Node ids on the Home artboard are prefixed with `I793:37872;776:24510;`, on Trip detail with `I793:37914;776:24510;` when used as full instance paths. Where main components exist their ids are given too.

| Icon | Where | Layer name | Node id (instance path suffix) | Size | Colour |
|---|---|---|---|---|---|
| Flight / plane | Home segment 1 label | `travel` (vector) | `793:37828` (in `793:37827`) | 14.58x14.58 | fill `#3d3d3d` |
| Hotel / bed | Home segment 2 label | `hotel` | `793:37838` (in `793:37837`) | 18x12 | fill `#3d3d3d` |
| Hotel / bed (blue) | Home segment 3 label | `hotel` | `793:37848` (in `793:37847`) | 18x12 | fill `#1852c6` |
| Plus (outline button) | Home segment buttons | `Group 1` w/ `Line 5`, `Line 6` | `793:37831`, `793:37841`, `793:37851` (lines `...32/33`, `...42/43`, `...52/53`) | 12x12, 1pt lines | `#3d3d3d` (var 3: `#b8b8b8`) |
| Event / calendar-flag (hidden by clip) | Home trip cards | `event` | `793:37863`, `793:37869` (in `Frame 35`) | 12x14 | fill `#a6d40d` |
| Plus (FAB) | Home + Detail FAB | `Group 1` (`Line 5`,`Line 6`) in `./button` | `776:24226` under `793:37871;776:24236` (home) and `793:35553;776:24236` (detail, inside itinerary sheet `793:37887`) | 10x10, 2pt lines | `#ffffff` |
| Avatar photo | Home nav | `Gigi` (rectangle, image fill) | `793:37858;776:24264;776:24259;11:677` | 32 circle | image |
| Category: flight | Detail segment rows | `travel` inside `./category icons` `type=travel` (main `793:33892`) | vector `793:33880` | 14.58 at (1,1) in 16 box | fill `#4733ff` |
| Category: hotel | Detail segment rows | `hotel` inside `type=stay` (main `793:33891`) | vector `793:33888` | 16x11 at (4,2) in 24x16 box | fill `#681916` |
| Category: activity (cup) | Detail row S4 | `Icon` inside `type=activity` (main `793:33890`) | vector `793:34048` | 14x13.33 in 14x13.33 box | stroke `#bd3d6e` 1.6pt, no fill |
| Status dot planning | Detail rows, notif sheet | `Ellipse 78` in `./status indicator` `state=planning` (main `781:27777`) | `781:27776` | 6x6 | `#ff6969` |
| Status dot confirmed | Detail rows S5,S6 | `Ellipse 78` in `state=confirmed` (main `793:27990`) | `793:27991` | 6x6 | `#34d399` |
| Settings (gear) | Detail nav | `Settings` in `Icon` (set `icon=settings, size=16`, main `287:13854`) | instance `793:37913;776:24269;776:24261;793:37912;68:763`, vector `68:15974` | 16, glyph 14.67 | stroke `#595959` 1.6pt |
| Calendar | Detail meta row | `Calendar` in `Icon` | instance `793:37894;68:247`, vector `68:15630` | 16, glyph 12x13.33 | stroke `#595959` 1.6pt |
| Share | Detail meta row | `Share` in `Icon` | instance `793:37895;68:769`, vector `68:15978` | 16, glyph 10.67x13.33 | stroke `#595959` 1.6pt |
| Chevron-down (font glyph U+F282) | Detail filter pills | text `icon` | `793:35310;793:28637;287:17274;287:17262` (also `...28638`, `...28639`) | 9pt, box 8x6 | `#414141` |
| Map bitmap | Detail map sheet | `./sheet` image fill | `793:37875;776:24117` (main `./sheet` `776:18678`) | 402x652 | image |
| Arrows in text | "All →", "← All trips" | text glyphs U+2192 / U+2190 | n/a | n/a | n/a |

Hidden / unused: third meta icon `793:37896`, `./nav` leading `Icon` `793:37899`, `component / status` `793:37892`.

---

## 6. Raw colour inventory (not in the known token list)
`#7e8743` flight card; `#ffb852` hotel card; `#1852c6` outline card border + type label; `#575757` / `#a8a8a8` card meta; `#c6c6c6` / `#b8b8b8` ghost plus button; `#a6d40d` (clipped event row); `#96ba3c` notification label; `#ff6969` planning dot; `#4733ff` flight icon; `#681916` hotel icon; `#bd3d6e` activity icon; `#282828` meta lines, most row titles; `#b0b0b0` hotel subtitle; `#b5b5b5` flight code; `#b6b6b6` "12 days"; `#c8c8c8` back link; `#595959` nav/meta icon strokes; `#414141` filter text; `#d0d0d0` filter-bar divider.

---

## 7. Flags: contradictions and ambiguities

- **F1 Margin mismatch.** Token `layout/grid/margin = 16`, but all home content below the nav sits at x=15 / right edge 387 (15pt margins): section headers, "All →", segment strip, trip cards. The nav (16) and detail screen (16) are fine. Likely a design slip; proposed: use 16 and accept 1pt drift, or use 15 to match pixels. 
- **F2 "Mixed weight" sentence is mixed colour only.** The trip-card sentence is a single weight (Greed Narrow **Bold**) throughout. The trip name runs are `#3d3d3d` (`text/subtle`), **not black**; lead-in/lead-out are `#9f9f9f`; only the "N days" run uses `soonness/*`.
- **F3 Row title colours inconsistent.** Detail row titles are `#000000` on S1 and S7 but `#282828` on S2-S6. Subtitle colour `#9f9f9f` (flights, museum) vs `#b0b0b0` (hotel rows). Likely overrides left over from component variants. Either normalise to one colour (suggest `#282828`) or keep per-row values to match pixels.
- **F4 Soonness threshold undefined.** 13 days -> `soonness/soon` `#45a13b`; 43 days -> `soonness/later` `#bfc388`. No intermediate colour or rule in the file.
- **F5 Clipped event row.** Each trip card contains a calendar-flag icon + "13 days" in `#a6d40d` at rel. y=200 (card is 160 tall, clip on). Invisible; the second card even says "13 days" for a 43-day trip. Skip it. The colour `#a6d40d` is not a token.
- **F6 Baseline mismatch** between "Upcoming trips" (baseline 323) and its "All →" (baseline 320); the first pair aligns (149/149). Recommended: baseline-align.
- **F7 Meta icon row right edge.** `Frame 47` is 44 wide at rel. x=328 of a 372 frame -> right edge at page x=388, 2pt past the 16pt margin (386). Align right edge to 386 to match the settings icon, or keep 388 to match pixels.
- **F8 Placeholder copy errors in the design** (copy verbatim as mock data but know they are wrong): "Check in: Casa Wabi" has subtitle "Check out at 11:00"; "Anthropology Museum" row carries flight code "AA2656"; all flights share code "AA2656"; "Hotel shuttle" and "Ride with Blanca" use the flight/plane icon (travel) with no subtitle; home Oaxaca trip is "Aug 3-21 / 13 days" but detail shows "April 21-May 2 / 12 days" and a Huatulco subtitle (layer name "Huatulco and Zihuatanejo"). Day 1 "Monday, April 21" is consistent with 2025 weekdays.
- **F9 RESOLVED.** `GT Standard Mono` and `GT Standard` S Black aren't in `_assets/fonts`, but Jacob confirmed **all monospace is GT Mechanik Semi**, so flight codes use `GTMechanikSemi-Medium` rather than a system fallback. The filter chevron uses the exported `icon-chevron-down` vector.
- **F10 Variant 3 of the timeline segment** (outlined, blue) has no documented meaning (probably "unassigned/needs attention" or "selected"); only the visuals above are specified.
- **F11 Notification sheet "okay" state**: only the 36pt sliver is designed. Label text `#96ba3c` on `#bee695` is low contrast. Dot red `#ff6969` is `state=planning`, which semantically contradicts an "okay" sheet.
- **F12 Segment/status mapping.** Dots red=planning, green=confirmed; the token list only has `status/confirmed #34d399`. Red `#ff6969` has no token.
- **F13 No safe-area handling in the design.** Nav content bottom is fixed at y=106 (home content starts y=136). On real devices use ~62pt top inset (iPhone 16 Pro) and match these values from the screen top.
- **F14 Shadow. RESOLVED \u2014 there are no shadows.** The extraction read a black 10% / blur 8 shadow on the home trip cards, but Jacob (the designer) confirmed the designs carry no shadows at all, so none are rendered. Treat the Figma value as a stray.
- **F15 Map sheet** is a raster fill, not a live map; the map content area (`content` slot) is empty.
- **F16 Dynamic sizes.** Several text nodes have fixed widths measured on the placeholder (e.g. title boxes); build with wrapping/intrinsic sizing, using the 158 / 320 / 306 max widths above.

## Measured font metrics, and the row-height gap they cause

Read from the OTFs in `Resources/Fonts` on 2026-12-22 (head/hhea/OS-2 tables,
upem 1000 for both):

| | cap height | ascent | descent | line box |
|---|---|---|---|---|
| Greed Narrow Bold TRIAL | .698 em | .898 | -.190 | **1.088 em** |
| GT Mechanik Semi Medium | .705 em | 1.028 | -.296 | **1.324 em** |

Figma trims every text box to cap height, but SwiftUI lays `Text` out by its
full line box. The spec's boxes are cap boxes, so any stack of `Text` views
lays out taller than drawn — by `(1.088 - .698) = .390 em` per Greed line and
`(1.324 - .705) = .619 em` per Mechanik line.

`DesignY.capTop` already corrects for this where a node is absolutely
positioned. It is **not** applied inside `SegmentRow`, which stacks its text
and lets the frames drive the row height:

| | spec | rendered | over |
|---|---|---|---|
| Row with subtitle | 54 | 12 + (1.088x20) + 8 + (1.324x12) + 12 = **69.7** | +15.7 |
| Row without subtitle | 40 | 12 + (1.088x20) + 12 = **45.8** | +5.8 |

Across the seven mock rows that is ~109pt of extra height on an 872pt artboard,
so the itinerary runs past where the design ends.

The font sizes themselves are right: Greed at 20pt gives a 13.96pt cap box
(spec 14), Mechanik at 12pt gives 8.46 (spec 8). Only the frames are wrong, so
the fix is to pin the row to 54/40 and lay the text out by cap box rather than
to change type sizes.

**Fixed 2026-12-22** by `CapText` (Theme.swift), which clamps a `Text` to its
cap box so stack spacing reads as the design's gaps, and by pinning
`SegmentRow` to 54/40. Verified on an iPhone 17 Pro simulator from the
accessibility tree, not by eye:

- Row pitch between with-subtitle rows: 100.4pt in tap space = **56pt** = card
  54 + gap 2.
- The 40pt row checks out against the next day header, which lands at 547.5pt
  measured and 547.5pt predicted.
- Cap-box bottoms are baselines, so bottom-aligning the title and flight code
  baseline-aligns them: both resolve to 395.5pt.
