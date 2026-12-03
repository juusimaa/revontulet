# Widget refresh button — design

Date: 2026-12-03 · Size: small change · Status: approved

## Why

The widget sometimes shows old data. The user wants to refresh it from the Home Screen without
opening the app, the way other widgets (e.g. Claude's usage widget) offer a refresh button next to
their automatic updates.

## Goals / non-goals

- Goal: a refresh button on the **small** and **medium** Home Screen widgets.
- Non-goal: Lock Screen families (circular, rectangular, inline) get no button.
- Non-goal: changing fetch rules. `force` stays false; a widget never bypasses the core's intervals.
- Anti-goal: a button that hides the level word or competes with it.

## Approaches

1. **Reload-only intent (picked).** `Button(intent:)` runs an empty `AppIntent`; WidgetKit reloads
   the timeline after `perform()`, and the existing `AuroraProvider.build` fetches when the data is
   ≥ 5 min old. Smallest change, one fetch path. Inside the 5-minute window nothing changes, which
   is correct: the magnetometers publish every 5 minutes, so nothing newer exists.
2. Force fetch on tap. Rejected: usually returns the same data, more load on FMI/NOAA, breaks the
   "never force" rule.
3. Intent fetches itself, then reloads. Rejected: same result as 1 with a second fetch path and a
   tighter time budget.

## Design

- **Intent:** `RefreshWidgetIntent: AppIntent` in the widget extension; `perform()` returns
  `.result()` and does nothing else.
- **View:** one `RefreshButton` view (`Button(intent: RefreshWidgetIntent())`), SF Symbol
  `arrow.clockwise`, 13 pt semibold, white at 0.7 opacity (the "place · age" tone), no background.
  Tap target at least 44 pt.
- **Placement:** top-right corner, opposite the aurora glyph, in both `SmallView` and `MediumView`.
  If the medium facts column leaves no room there (checked in the simulator), it moves into the
  headline's glyph row.
- **Feedback:** `invalidatableContent()` on the level and age text, so the system dims them while
  the reload runs. No spin animation (widgets cannot animate continuously).
- **When shown:** `current`, `stale`, `noData`. Hidden for `noPlace` and `sample`.
- **Tap elsewhere:** unchanged, opens the app (no `widgetURL`).
- **VoiceOver:** both views merge children into one label with `children: .ignore`; the button sits
  outside that merged element and has its own label "Refresh" (localized fi/sv).
- **Spec update:** `specs/004-ios-widgets/spec.md` (out-of-scope line) and
  `specs/004-ios-widgets/contracts/widget-refresh.md` (Tap behaviour) mention the button.

## Left to the builder

Exact padding to align the symbol with the glyph's baseline; how the 44 pt hit area is made
(`contentShape` / frame) without shifting the layout; verified by simulator screenshots of small
and medium in each state.
