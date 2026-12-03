# Widget Refresh Button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A refresh button on the small and medium Home Screen widgets that reloads the timeline.

**Architecture:** `Button(intent: RefreshWidgetIntent())` runs an empty `AppIntent`; WidgetKit reloads
the timeline after `perform()`, and the unchanged `AuroraProvider.build` fetches if the data is due.
One rule on `AuroraEntry` decides when the button shows, so the app test target can test it.

**Tech Stack:** SwiftUI, WidgetKit, AppIntents (iOS 26), Swift Testing, XcodeGen.

**Spec:** `docs/superpowers/specs/2026-12-03-widget-refresh-button-design.md`

## Global Constraints

- Small and medium families only; no button on `accessoryCircular`, `accessoryRectangular`, `accessoryInline`.
- No change to `AuroraProvider`, `WidgetDataLoader` or `WidgetRefreshPolicy`; `force` stays false.
- Symbol `arrow.clockwise`, 13 pt semibold, `.white.opacity(0.7)`, no background; hit target ≥ 44 pt.
- Label/title uses the existing `"Refresh"` key in `Revontulet/Resources/Localizable.xcstrings` (fi "Päivitä", sv "Uppdatera"); add no new strings.
- No `widgetURL`; a tap outside the button still opens the app.
- The Xcode project is generated: run `xcodegen generate` after adding files; never commit `Revontulet.xcodeproj`.

## Review Focus

- Medium widget with a tall facts column: the button must not overlap the R/station line; fall back to the headline glyph row if it does.
- VoiceOver: the button must be reachable as its own element ("Refresh"), not swallowed by `accessibilityElement(children: .ignore)`.
- Accessibility text sizes on medium (facts column hidden): button still in the corner, level word not truncated.
- Stale state: button shows and stays at 0.7 opacity (not dimmed further with the facts).
- Gallery/placeholder (`sample`) and `noPlace`: no button. Pinned by Task 1's tests.

---

### Task 1: When the button shows

**Files:**
- Modify: `Shared/Widgets/AuroraEntry.swift`
- Test: `RevontuletTests/WidgetProviderTests.swift` (or a new `RevontuletTests/WidgetEntryTests.swift`)

**Interfaces:**
- Produces: `AuroraEntry.showsRefresh: Bool` — true for `.current`, `.stale`, `.noData`; false for `.noPlace`, `.sample`.

- [ ] **Step 1: Write the failing test**

```swift
@Test func refreshShowsOnlyWhenAFetchCanHelp() {
    let now = Date(timeIntervalSince1970: 1_790_000_000)
    let snapshot = AuroraEntry.sample(at: now).snapshot!
    #expect(AuroraEntry(date: now, state: .current(snapshot), placeName: "Oulu").showsRefresh)
    #expect(AuroraEntry(date: now, state: .stale(snapshot), placeName: "Oulu").showsRefresh)
    #expect(AuroraEntry(date: now, state: .noData, placeName: "Oulu").showsRefresh)
    #expect(!AuroraEntry(date: now, state: .noPlace, placeName: "").showsRefresh)
    #expect(!AuroraEntry.sample(at: now).showsRefresh)
}
```

- [ ] **Step 2: Run it, expect a compile failure** (`showsRefresh` missing)

Run: `xcodegen generate && xcodebuild test -project Revontulet.xcodeproj -scheme Revontulet -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -only-testing:RevontuletTests`

- [ ] **Step 3: Add `var showsRefresh: Bool` to `AuroraEntry`** (a `switch state`, one-line doc comment: no button where a fetch cannot help).

- [ ] **Step 4: Run the same command; expect all RevontuletTests to pass.**

- [ ] **Step 5: Commit** `feat(widgets): when the refresh button shows`

### Task 2: Intent, button and placement

**Files:**
- Create: `RevontuletWidgets/RefreshWidgetIntent.swift`
- Create: `RevontuletWidgets/Views/RefreshButton.swift`
- Modify: `RevontuletWidgets/Views/SmallView.swift`, `RevontuletWidgets/Views/MediumView.swift`
- Modify: `specs/004-ios-widgets/spec.md:300`, `specs/004-ios-widgets/contracts/widget-refresh.md` (Tap behaviour)

**Interfaces:**
- Consumes: `AuroraEntry.showsRefresh` (Task 1).
- Produces: `struct RefreshWidgetIntent: AppIntent` (`static let title: LocalizedStringResource = "Refresh"`, `perform() async throws -> some IntentResult` returning `.result()`); `struct RefreshButton: View` (no parameters).

- [ ] **Step 1: Create `RefreshWidgetIntent`.** Doc comment: does nothing; WidgetKit reloads the timeline after `perform`, and the provider fetches when due.

- [ ] **Step 2: Create `RefreshButton`.** `Button(intent: RefreshWidgetIntent())` with `Image(systemName: "arrow.clockwise")` per Global Constraints, `.buttonStyle(.plain)`, a 44×44 `contentShape(Rectangle())` hit area that does not grow the layout (e.g. negative padding / overlay), `.accessibilityLabel(Text("Refresh"))`.

- [ ] **Step 3: Place it in both views.** Add `.overlay(alignment: .topTrailing) { if entry.showsRefresh { RefreshButton() } }` on the view *outside* the `.accessibilityElement(children: .ignore)` element, so VoiceOver reaches it. Align its centre with the `AuroraGlyph` row (16 pt). Add `.invalidatableContent()` to the level word and the age/`LeadAndAge` lines in both views.

- [ ] **Step 4: Build and check visually.** `xcodegen generate`, build and run the `RevontuletWidgets` scheme on the iPhone 17 Pro simulator, add small and medium widgets to the Home Screen, screenshot (`xcrun simctl io booted screenshot …`). Check: corner aligned with the glyph; medium facts column not overlapped (else move the button into `MediumHeadline`'s glyph row); stale and no-data states; accessibility XL text on medium. Also check the `#Preview`s still render.

- [ ] **Step 5: Check it works.** Tap the button on a widget whose age is ≥ 5 min: the content dims, then the age reads "Just now" (or a fresher age). Tap outside the button: the app opens.

- [ ] **Step 6: Update the spec text.** In `spec.md`, change the out-of-scope line to drop "interactive widget buttons" and note the small/medium refresh button. In `contracts/widget-refresh.md` Tap behaviour, add: small and medium have a refresh button (top right) that reloads the timeline; the rest of the widget opens the app.

- [ ] **Step 7: Run the full test command from Task 1; expect pass. Commit** `feat(widgets): refresh button on small and medium widgets`
