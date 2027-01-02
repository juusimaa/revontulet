# Tasks: iPad Support

**Input**: [spec.md](spec.md), [plan.md](plan.md)

## Phase 1: Wide layout, app still iPhone only

- [x] T001 Add the width rule in `Revontulet/MainScreen/MainScreenLayout.swift` with tests in `RevontuletTests/MainScreenLayoutTests.swift` (FR-001, FR-002)
- [x] T002 Show the two pages side by side in `MainScreenView.swift`, without page dots and with the sky moving (FR-001, FR-005, FR-006)
- [x] T003 Limit the page content to 600 pt in `MainScreenView.swift` and `StationMapPage.swift` (FR-003)
- [ ] T004 Run the unit and UI tests on an iPhone simulator and compare the main screen with 5.2 (FR-004)
- [ ] T005 Run the `ios-ui-craft` screenshot loop in resized windows around 600 and 800 pt, in fi, sv and en, with the largest text size and VoiceOver

## Phase 2: Turn on iPad

- [x] T006 In `project.yml`, set `TARGETED_DEVICE_FAMILY` to `"1,2"` for the app and the widgets, and allow all orientations on iPad (FR-007)
- [x] T007 Give the launch screen artwork that works in landscape
- [x] T008 Change "this iPhone" to "this device" in `Localizable.xcstrings`, in fi, sv and en (FR-008)
- [x] T009 Make the map UI tests work when the map is already visible, add one that turns an iPad mini with the forecast sheet and "Details" open
- [ ] T010 Run all UI tests on an iPhone simulator, an iPad mini and a larger iPad (run 2027-01-01; six still fail, listed in PR #36)
- [x] T011 Check the sheets and the widgets on iPad
- [ ] T014 Check the launch screen on iPad in both orientations (was black in 5.3 build 50, image since made smaller; check the next TestFlight build)

## Phase 3: Release

- [x] T012 Test on a real iPad through TestFlight: alerts, location, widgets and smooth animation
- [x] T013 Update the README, privacy policy, support page and App Store texts, and take 13-inch screenshots
