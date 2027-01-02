# Implementation Plan: iPad Support

**Date**: 2027-01-01 | **Spec**: [spec.md](spec.md)

## Summary

Two pull requests. The first adds the wide layout while the app is still iPhone only, so it can be
dropped or changed freely. The second turns iPad on.

`MainScreenLayout` turns the window's width and the text size into one of two layouts.
`MainScreenView` shows the same two pages either in the existing pager or in an `HStack`. The
iPhone keeps the pager it has today.

## Technical Context

**Language/Version**: Swift 6.4, SwiftUI, iOS 26.0+. No new dependency, no change to `AuroraCore` or
the server.

**Testing**: Unit tests for the width rule. UI tests run on an iPad simulator in the second pull
request, because the first one leaves the app iPhone only.

**Known limit**: Crossing 800 pt rebuilds the pages, which an iPad mini does every time it turns. The
tapped station, an open "Details" panel and an open forecast sheet are kept; the scroll position is
not.

**Launch screen**: iPad gets its own square image, `launch-artwork@2x~ipad.png`, which the existing
storyboard crops in either orientation. It was drawn with a port of `tools/render-store-header.swift`,
because that script needs macOS; running the script replaces it with nearly the same picture.
The first version, 2752 × 2752, showed as plain black on a real iPad: decoded it takes 30 MB, and iOS
allows a launch screen about 25 MB. It now ships at 1890 × 1890 (14 MB), under a new file name
because iOS caches the launch screen, and works on a real iPad. To check a launch screen, open the app paused:
`xcrun devicectl device process launch --device <id> --start-stopped --terminate-existing fi.juusimaa.revontulet`.

## Constitution Check

| Principle | Result |
|---|---|
| I. Open Data Only | Pass: no new data or requests |
| II. Privacy by Design | Pass: nothing new is read, stored or sent |
| III. Shared Core, Native Shells | Pass: layout only, in the app |
| IV. Test-First | Pass: the width rule has unit tests |
| V. Performance & Efficiency | Pass: the moving sky is smooth on a real iPad |
| VI. Native, Polished UX | Pass: checked in resized windows, three languages and the largest text size |

## Complexity Tracking

| Deviation | Why | Before release |
|---|---|---|
| The layout was written without the `ios-ui-craft` screenshot loop (principle VI) | It was written where Xcode is not available | Done afterwards, T005 in [tasks.md](tasks.md) |
