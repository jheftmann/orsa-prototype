# Orsa iOS prototype

Throwaway SwiftUI prototype for studying one navigation pattern before committing to it in
the Orsa design system. **Deliberately separate from `orsa-app`** — no shared code, no
networking of its own (the map is Apple's and loads its own tiles), no auth, mock data only.
Not a branch of that repo: the two have zero overlap.

Source design: [Orsa App — Main](https://www.figma.com/design/bArzY9vH53WTqJ1iu1g1VA/Orsa-App--Main-?node-id=469-3780),
section `mobile prototype` (469:3780) plus the two `scroll storyboard` sections.

## The pattern

Three panels — Notifications, Map, Itinerary — in a **fixed back-to-front stacking order**
that never changes. Exactly one is expanded at a time.

- The header sits on the background layer. It never moves; cards scroll *over* it.
- Panels **behind** the expanded one collapse to 48pt slivers under the header, and slide up
  (at `Layout.sliverParallax`) until they clamp there and get covered.
- Panels **in front of** the expanded one dock to the bottom edge and stay put no matter how
  far you scroll.
- Itinerary is frontmost, so it is never a top sliver — collapsed Itinerary always docks at
  the bottom. That's why tapping Notifications or Map slides it down.

Implementation note: the expanded card's `ScrollView` frame starts *below* the top slivers so
they stay tappable, and `.scrollClipDisabled()` lets its content still draw upward over them
and the header. A full-screen scroll view with a transparent spacer does not work — it
swallows taps across its whole frame.

## Run

```bash
xcodegen generate && open OrsaProto.xcodeproj
```

`project.yml` is the source of truth; the `.xcodeproj` is generated and gitignored.

## Tunables

`Layout` in `Sources/Model.swift` — sliver height, corner radius, and `sliverParallax`
(0 = top slivers hold position, 1 = they track the expanded card exactly).
