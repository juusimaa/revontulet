# Feature Specification: iPad Support

**Created**: 2027-01-01

**Status**: In progress. This spec covers the whole feature; [tasks.md](tasks.md) shows what is built.

## Overview

The app is built for iPhone. In a wide window its cards stretch from edge to edge and the map of
Finland, which is tall and narrow, stays a strip in the middle. This feature gives wide windows a
layout of their own and then turns iPad on. It adds no data, calculation or network request.

The window's width decides the layout, not the device: iPad windows can be any size, and an iPhone
app built with the iOS 27 SDK is resizable on iPad and in iPhone Mirroring.

## User Scenarios & Testing

### User Story 1 - The chance and the map together (Priority: P1)

In a wide window the user sees the chance on the left and the map of Finland on the right, without
swiping.

1. **Given** a window at least 800 pt wide, **When** the main screen opens, **Then** the chance and
   the map are side by side and there are no page dots.
2. **Given** that layout, **When** the user taps a station, **Then** its details show under the map
   and the chance stays as it was.
3. **Given** a tapped station, **When** the window is resized across 800 pt, **Then** the same
   station is still selected, and an open "Details" panel or forecast sheet stays open.
4. **Given** that layout and no tapped station, **Then** the map selects the station behind the chance.

### User Story 2 - A readable page in a medium window (Priority: P1)

1. **Given** a window under 800 pt, **When** the main screen opens, **Then** the user swipes between
   the chance and the map as before.
2. **Given** a window wider than an iPhone but under 800 pt, **Then** the content is at most 600 pt
   wide and centred.

### User Story 3 - The app on iPad (Priority: P2)

1. **Given** an iPad in any orientation and window size, **Then** the app, its sheets, its widgets
   and the launch screen look designed for it.
2. **Given** alerts turned on, **Then** the iPad receives them like an iPhone.

## Requirements

- **FR-001**: The chance and the map MUST be side by side at 800 pt and wider, and separate pages
  below that.
- **FR-002**: At accessibility text sizes the pages MUST stay separate at every width.
- **FR-003**: Page content MUST NOT grow wider than 600 pt.
- **FR-004**: The layout on an iPhone MUST NOT change, except that at accessibility text sizes the
  content fades out above the page dots instead of running under them.
- **FR-005**: The aurora background MUST keep moving while the chance is visible, whichever page was
  selected last.
- **FR-006**: VoiceOver MUST read one half to the end before the other.
- **FR-007**: The app and the widgets MUST support iPad in all orientations; iPhone stays portrait.
- **FR-008**: No text in the app may call an iPad an iPhone.

## Out of Scope

Several windows, keyboard shortcuts, and large or extra large widgets.

## Assumptions

- Dropping iPad after a release that supports it is treated as impossible, so FR-007 comes last.
