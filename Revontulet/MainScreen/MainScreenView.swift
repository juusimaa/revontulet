import AuroraCore
import StoreKit
import SwiftUI

/// "Should I go outside and look?" at a glance (contracts/main-screen-states.md).
struct MainScreenView: View {
    let model: MainScreenModel
    let alerts: AlertSettingsModel

    @State private var isChoosingPlace = false
    @State private var isShowingAlerts = false
    /// The status bar and toolbar height above the pages, and the home indicator height below
    /// them; the pages lay out within these while drawing under them.
    @State private var insets = EdgeInsets()
    /// The window's width, which decides between swiping and side by side.
    @State private var width: CGFloat = 0
    /// Kept here so the tapped station survives a change of layout.
    @State private var selectedStationID: Station.ID?
    /// Kept here like the station, so turning an iPad mini does not close what the user opened.
    @State private var detailsExpanded = false
    @State private var isShowingOutlook = false
    @State private var outlookNight: NightKind = .tonight
    /// The chance for one place, or the map of Finland; remembered across launches (issue #2).
    @AppStorage(Self.pageKey) private var page = Page.chance
    static let pageKey = "mainScreenPage"

    enum Page: String {
        case chance
        case map
    }

    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var layout: MainScreenLayout {
        MainScreenLayout(width: width, isAccessibilitySize: dynamicTypeSize.isAccessibilitySize)
    }

    var body: some View {
        NavigationStack {
            Group {
                pages
            }
            // The pages reach under the toolbar and the home indicator, so content scrolls under
            // the floating buttons and off the bottom edge instead of being cut at the safe area,
            // and fades out under the buttons (issue #11). The fade sits here, not on the pages:
            // inside the pager they see no safe area, so they get it back as padding.
            .ignoresSafeArea(.container)
            .onGeometryChange(for: EdgeInsets.self) { $0.safeAreaInsets } action: { insets = $0 }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .mask {
                // Clear under the status bar, fading in over the toolbar.
                GeometryReader { proxy in
                    VStack(spacing: 0) {
                        LinearGradient(
                            stops: [.init(color: .clear, location: 0.4), .init(color: .black, location: 1)],
                            startPoint: .top, endPoint: .bottom)
                            .frame(height: proxy.safeAreaInsets.top)
                        Color.black
                        if dotsNeedClearing {
                            LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: Self.dotsFade)
                            Color.clear
                                .frame(height: Self.dotsHeight + proxy.safeAreaInsets.bottom)
                        }
                    }
                    .ignoresSafeArea()
                }
            }
            .overlay(alignment: .bottom) {
                if layout == .pages {
                    PageDots(page: $page)
                        .padding(.bottom, 12)
                }
            }
            .background { SkyBackground(level: level, animated: skyIsVisible, leavesRoomForMap: layout == .sideBySide).environment(\.colorScheme, systemColorScheme) }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Change place", systemImage: "mappin.and.ellipse") { isChoosingPlace = true }
                        .accessibilityIdentifier("changePlaceButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    AlertsButton(isOn: alerts.isOn) { isShowingAlerts = true }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task { await model.userRefresh() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                            .symbolEffect(.rotate, options: .repeat(.continuous), isActive: model.isRefreshing)
                    }
                    .disabled(model.isRefreshing)
                    .accessibilityIdentifier("refreshButton")
                }
            }
        }
        // Text sits on a night sky in both appearances.
        .environment(\.colorScheme, .dark)
        // Cached result first, then refreshes every 5 minutes; cancelled when the app leaves the foreground.
        .task(id: scenePhase) {
            if scenePhase == .active {
                ReviewPrompt().recordUse()
                await model.runWhileActive()
            }
        }
        .task(id: canAskForReview) {
            guard canAskForReview, !ProcessInfo.processInfo.arguments.contains(where: { $0.hasPrefix("-uiTest") })
            else { return }
            try? await Task.sleep(for: .seconds(4))
            let prompt = ReviewPrompt()
            guard !Task.isCancelled, !isShowingSheet, prompt.isDue else { return }
            requestReview()
            prompt.markAsked()
        }
        .sensoryFeedback(.warning, trigger: model.isOffline) { _, offline in offline }
        .sensoryFeedback(.selection, trigger: model.selection)
        .sensoryFeedback(.selection, trigger: page)
        // Opening an aurora alert shows this screen with newly fetched data (no deep link).
        .onReceive(NotificationCenter.default.publisher(for: .auroraAlertOpened)) { _ in
            Task { await model.alertOpened() }
        }
        .sheet(isPresented: $isShowingAlerts) {
            AlertSettingsView(model: alerts) {
                isShowingAlerts = false
                isChoosingPlace = true
            }
        }
        .sensoryFeedback(.selection, trigger: isShowingOutlook) { _, showing in showing }
        .onChange(of: model.outlook?.outlook == nil) { _, isMissing in
            if isMissing { isShowingOutlook = false }
        }
        .sheet(isPresented: $isShowingOutlook) {
            if let outlook = model.outlook?.outlook {
                // Keeps the forecast's age current while the sheet is open.
                TimelineView(.periodic(from: .now, by: 30)) { _ in
                    OutlookDetailsSheet(outlook: outlook, now: model.now(), initialNight: outlookNight)
                }
            }
        }
        .sheet(isPresented: $isChoosingPlace) {
            PlacePickerView(
                resolver: model.placeResolver, selection: model.selection,
                preferSwedish: MainScreenModel.prefersSwedish
            ) { selection in
                Task { await model.choose(selection) }
            }
        }
    }

    /// The chance and the map: one at a time with a swipe between them, or both in a wide window.
    @ViewBuilder
    private var pages: some View {
        switch layout {
        case .pages:
            TabView(selection: $page) {
                chancePage.tag(Page.chance)
                mapPage.tag(Page.map)
            }
            // The system dots would sit on the home indicator once the pager reaches under it.
            .tabViewStyle(.page(indexDisplayMode: .never))
        case .sideBySide:
            HStack(spacing: 0) {
                // Each half is a group, so VoiceOver reads one to the end before the other.
                chancePage.accessibilityElement(children: .contain)
                mapPage.accessibilityElement(children: .contain)
            }
        }
    }

    /// Wide windows at accessibility text sizes are short for their content, so it always runs under
    /// the page dots; there it fades out above them.
    private var dotsNeedClearing: Bool {
        layout == .pages && width >= MainScreenLayout.sideBySideMinimumWidth
    }
    private static let dotsHeight: CGFloat = 32
    private static let dotsFade: CGFloat = 24

    private var chancePage: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaPadding(.top, insets.top)
            .safeAreaPadding(.bottom, insets.bottom + (dotsNeedClearing ? Self.dotsFade : 0))
    }

    private var mapPage: some View {
        StationMapPage(readings: model.stationReadings, status: model.stationMapStatus,
                       showsPageDots: layout == .pages,
                       headlineStationID: layout == .sideBySide ? headlineStationID : nil,
                       chanceExplainsMissingData: layout == .sideBySide && model.state == .noData,
                       selectedID: $selectedStationID)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaPadding(.top, insets.top)
            .safeAreaPadding(.bottom, insets.bottom)
            .accessibilityIdentifier("stationMapPage")
    }

    /// A fresh result is on screen, and it does not send the user outside right now.
    private var canAskForReview: Bool {
        guard scenePhase == .active, !model.isRefreshing, case .result(let result, _) = model.state
        else { return false }
        return result.chance.level != .high && model.freshness(of: result, at: model.now()) == .current
    }

    /// Asks UIKit, so every sheet counts.
    private var isShowingSheet: Bool {
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        return scene?.keyWindow?.rootViewController?.presentedViewController != nil
    }

    private var chooseMunicipalityButton: some View {
        Button("Choose municipality") { isChoosingPlace = true }
            .accessibilityIdentifier("chooseMunicipalityButton")
    }

    /// The outlook does not need R, so it stays when the headline has no data.
    @ViewBuilder
    private var outlookWithoutHeadline: some View {
        if let outlook = model.outlook {
            OutlookSectionView(snapshot: outlook, now: model.now(), showDetails: showOutlook)
                .padding(.top, 24)
                .multilineTextAlignment(.leading)
        }
    }

    /// The sky stands still behind the map when it has the whole window, and behind the sheets.
    private var skyIsVisible: Bool {
        (page == .chance || layout == .sideBySide) && !isShowingAlerts && !isChoosingPlace
    }

    private func showOutlook(at night: NightKind) {
        outlookNight = night
        isShowingOutlook = true
    }

    private var headlineStationID: Station.ID? {
        if case .result(let result, _) = model.state { result.reading.station.id } else { nil }
    }

    private var level: ChanceLevel? {
        if case .result(let result, _) = model.state { result.chance.level } else { nil }
    }

    @ViewBuilder
    private var content: some View {
        switch model.state {
        case .result(let result, let placeName):
            ResultView(model: model, result: result, placeName: placeName,
                       detailsExpanded: $detailsExpanded, showOutlook: showOutlook,
                       isBesideMap: layout == .sideBySide)
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
        case .determiningLocation:
            StatusView(symbol: "location.circle", title: "Finding your location",
                       message: "Your location stays on this device.", showsProgress: true) {
                chooseMunicipalityButton
                    .buttonStyle(.glass)
            }
        case .loading:
            StatusView(symbol: "sparkles", title: "Fetching aurora data",
                       message: "Magnetometer and cloud observations from FMI.", showsProgress: true)
        case .noData where model.isOffline:
            StatusView(symbol: "wifi.slash", title: "You're offline",
                       message: "Aurora data from FMI is needed to show a chance. Connect to the internet and try again.") {
                Button("Retry") { Task { await model.userRefresh() } }
                    .buttonStyle(.glassProminent)
                    .accessibilityIdentifier("retryButton")
                outlookWithoutHeadline
            }
            .accessibilityIdentifier("offlineNoData")
        case .noData:
            StatusView(symbol: "antenna.radiowaves.left.and.right.slash", title: "No aurora data right now",
                       message: "FMI's measurements could not be loaded. Try again in a moment.") {
                Button("Retry") { Task { await model.userRefresh() } }
                    .buttonStyle(.glassProminent)
                    .accessibilityIdentifier("retryButton")
                outlookWithoutHeadline
            }
        case .locationDenied:
            StatusView(symbol: "location.slash", title: "Location access is off",
                       message: "Choose a municipality, or allow location access in Settings to see the chance where you are.") {
                VStack(spacing: 12) {
                    chooseMunicipalityButton
                        .buttonStyle(.glassProminent)
                    OpenSettingsButton()
                }
            }
            .accessibilityIdentifier("locationDenied")
        case .outsideCoverage:
            StatusView(symbol: "globe.europe.africa", title: "Outside coverage area",
                       message: "Revontulet covers Finland only. Choose a Finnish municipality to see its chance.") {
                chooseMunicipalityButton
                    .buttonStyle(.glassProminent)
            }
            .accessibilityIdentifier("outsideCoverage")
        }
    }
}

/// Opens the alert settings. The bell is filled while alerts are on, and the label says so in
/// words, never by the symbol alone.
private struct AlertsButton: View {
    let isOn: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Aurora alerts", systemImage: isOn ? "bell.fill" : "bell")
                .contentTransition(.symbolEffect(.replace))
        }
        .accessibilityLabel(Text(isOn ? "Aurora alerts, on" : "Aurora alerts, off"))
        .accessibilityIdentifier("alertsButton")
    }
}

/// The page dots under the pager, drawn here instead of by the pager so they stay above the home
/// indicator while the pages reach under it. A tap goes to the other page, like the system dots.
private struct PageDots: View {
    @Binding var page: MainScreenView.Page

    private static let pages: [MainScreenView.Page] = [.chance, .map]
    private var index: Int { Self.pages.firstIndex(of: page) ?? 0 }

    var body: some View {
        HStack(spacing: 9) {
            ForEach(Self.pages, id: \.self) { item in
                Circle()
                    .fill(.white.opacity(item == page ? 1 : 0.35))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 26)
        .contentShape(.rect)
        .onTapGesture { show(index == 0 ? 1 : 0) }
        .animation(.smooth(duration: 0.2), value: page)
        .accessibilityElement()
        .accessibilityLabel(Text("Page"))
        .accessibilityValue(Text("Page \(index + 1) of \(Self.pages.count)"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: show(index + 1)
            case .decrement: show(index - 1)
            @unknown default: break
            }
        }
        .accessibilityIdentifier("pageDots")
    }

    private func show(_ newIndex: Int) {
        guard Self.pages.indices.contains(newIndex) else { return }
        withAnimation { page = Self.pages[newIndex] }
    }
}

// MARK: - Result

private struct ResultView: View {
    let model: MainScreenModel
    let result: AuroraResult
    let placeName: String
    @Binding var detailsExpanded: Bool
    let showOutlook: (NightKind) -> Void
    let isBesideMap: Bool

    private var outlookShown: Bool { model.outlook?.outlook != nil }

    var body: some View {
        ScrollView {
            // Re-evaluated every 30 s so the data age and the outdated badge stay current.
            TimelineView(.periodic(from: .now, by: 30)) { _ in
                let now = model.now()
                let freshness = model.freshness(of: result, at: now)
                VStack(alignment: .leading, spacing: 0) {
                    PlaceHeader(name: placeName, source: result.place.source, isBesideMap: isBesideMap)
                        .padding(.top, 20)
                    if freshness == .offline {
                        OfflineNotice { Task { await model.userRefresh() } }
                            .padding(.top, 24)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    Hero(result: result, freshness: freshness)
                        .padding(.top, freshness == .offline ? 40 : 72)
                    // The data age and station belong to the headline; the forecast comes after them.
                    MeasurementLine(result: result, freshness: freshness, now: now)
                        .padding(.top, 28)
                    if let soon = model.outlook?.soon {
                        SoonLine(soon: soon, headline: result)
                            .padding(.top, 28)
                    }
                    if let outlook = model.outlook {
                        OutlookSectionView(snapshot: outlook, now: now, measuredActivity: result.reading.activity,
                                           showDetails: showOutlook)
                            .padding(.top, 32)
                    }
                    ChanceDetailsView(result: result, soon: model.outlook?.soon, now: now, expanded: $detailsExpanded)
                        .padding(.top, outlookShown ? 16 : 40)
                }
                .animation(.bouncy, value: freshness)
                .animation(.bouncy, value: model.outlook)
            }
            .pageContentWidth()
            .padding(.horizontal, 24)
            .padding(.bottom, 32)
        }
        .scrollBounceBehavior(.always)
        // No bar behind the toolbar: the buttons float on the sky, and content scrolling under
        // them fades out instead (the mask on the pager), so it never collides with them (issue #11).
        .scrollEdgeEffectHidden(true, for: .top)
        .refreshable { await model.userRefresh() }
        // Only refreshes the user asked for; the 5-minute background refresh stays silent.
        .sensoryFeedback(.success, trigger: model.userRefreshesCompleted)
    }
}

extension View {
    /// Fills a page up to a readable width and centres there, so wide windows get margins instead
    /// of stretched cards.
    func pageContentWidth() -> some View {
        frame(maxWidth: MainScreenLayout.maximumContentWidth, alignment: .leading)
            .frame(maxWidth: .infinity)
    }
}

private struct PlaceHeader: View {
    let name: String
    let source: PlaceSource
    /// Takes the size and spacing of the map's header, so the two line up.
    let isBesideMap: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: isBesideMap ? 6 : 4) {
            Text(name)
                .font((isBesideMap ? Font.title : .largeTitle).weight(.semibold))
            Label {
                Text(source == .currentLocation ? "Current location" : "Chosen manually")
            } icon: {
                Image(systemName: source == .currentLocation ? "location.fill" : "mappin")
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("placeName")
    }
}

private struct Hero: View {
    let result: AuroraResult
    let freshness: MainScreenModel.Freshness

    /// The level is the largest text on screen at every Dynamic Type size.
    @ScaledMetric(relativeTo: .largeTitle) private var levelSize = 76.0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Chance to see the aurora")
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .tracking(1.2)
                .foregroundStyle(.secondary)
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            Text(result.chance.level.title)
                .font(.system(size: levelSize, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
                .contentTransition(.numericText())
                .opacity(levelOpacity)
            // Capped so the level stays larger: it cannot wrap and shrinks to fit the width instead.
            Text(result.reason.title)
                .font(.title2.weight(.medium))
                .foregroundStyle(.white.opacity(0.85))
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            LevelMeter(level: result.chance.level)
                .padding(.top, 8)
                .opacity(levelOpacity)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Chance to see the aurora"))
        .accessibilityValue(accessibilityValue)
        .accessibilityIdentifier("chanceHeadline")
        .animation(.bouncy, value: result.chance.level)
    }

    /// An old measurement dims the level. Offline it stays bright: the notice above already says so.
    private var levelOpacity: Double { freshness == .outdated ? 0.6 : 1 }

    private var accessibilityValue: Text {
        let level = Text(result.chance.level.title), reason = Text(result.reason.title)
        return switch freshness {
        case .current: Text("\(level), \(reason)")
        case .outdated: Text("\(level), \(reason), outdated")
        case .offline: Text("\(level), \(reason), not updating")
        }
    }
}

/// Three bars for Low, Moderate and High; None leaves all empty. Decorative: the level is text.
private struct LevelMeter: View {
    let level: ChanceLevel

    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...3, id: \.self) { step in
                Capsule()
                    .fill(step <= level.rawValue ? AnyShapeStyle(Self.glow) : AnyShapeStyle(.white.opacity(0.16)))
                    .frame(width: 36, height: 6)
            }
        }
        .accessibilityHidden(true)
    }

    private static let glow = LinearGradient(
        colors: [Color(red: 0.24, green: 0.96, blue: 0.62), Color(red: 0.16, green: 0.80, blue: 0.78)],
        startPoint: .leading, endPoint: .trailing)
}

private struct MeasurementLine: View {
    let result: AuroraResult
    let freshness: MainScreenModel.Freshness
    let now: Date

    /// When the sky next stops being too light at this place; nil when it stays light all day.
    /// Recomputed when the place or the minute changes, not on every render.
    @State private var nextDarkness: Date?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Label {
                    Text("Measured \(Formatting.age(of: result.reading.measuredAt, now: now))")
                } icon: {
                    Image(systemName: "clock")
                }
                .accessibilityIdentifier("dataAge")
                if freshness != .current {
                    OutdatedBadge(isOffline: freshness == .offline)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
            }
            Label {
                Text("\(result.reading.station.name) station, \(Formatting.distance(result.distanceToStationKm))")
            } icon: {
                Image(systemName: "antenna.radiowaves.left.and.right")
            }
            .accessibilityIdentifier("station")
            if result.darkness == .tooLight, let dark = nextDarkness {
                Label {
                    Text("Dark enough from \(dark.formatted(date: .omitted, time: .shortened))")
                } icon: {
                    Image(systemName: "moon.stars")
                }
                .accessibilityIdentifier("darkAfter")
            }
            if result.usedMoreDistantStation {
                Label("The nearest station has no recent data, so a more distant one is used.",
                      systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.yellow.opacity(0.9))
            }
        }
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.8))
        .labelStyle(DataLabelStyle())
        .onChange(of: darknessKey, initial: true) {
            nextDarkness = darknessKey.needed
                ? SolarPosition.nextDarkness(
                    latitude: result.place.coordinate.latitude, longitude: result.place.coordinate.longitude,
                    after: now)
                : nil
        }
    }

    private struct DarknessKey: Equatable {
        let latitude: Double, longitude: Double, minute: Int, needed: Bool
    }

    private var darknessKey: DarknessKey {
        DarknessKey(
            latitude: result.place.coordinate.latitude, longitude: result.place.coordinate.longitude,
            minute: Int(now.timeIntervalSince1970 / 60), needed: result.darkness == .tooLight)
    }
}

/// Marks a result that is not current: older than 30 minutes, or not refreshable right now.
private struct OutdatedBadge: View {
    let isOffline: Bool

    var body: some View {
        Label(isOffline ? "Not updating" : "Outdated",
              systemImage: isOffline ? "wifi.slash" : "clock.badge.exclamationmark")
            .labelStyle(.titleAndIcon)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Self.amber)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Self.amber.opacity(0.16), in: .capsule)
            .overlay(Capsule().strokeBorder(Self.amber.opacity(0.35), lineWidth: 0.5))
            .accessibilityIdentifier("outdatedBadge")
    }

    static let amber = Color(red: 1.0, green: 0.78, blue: 0.36)
}

/// Shown above a cached result when new data cannot be fetched.
private struct OfflineNotice: View {
    let retry: () -> Void

    var body: some View {
        // Retry sits under the message so long translations never squeeze the text.
        HStack(alignment: .firstTextBaseline, spacing: 14) {
            Image(systemName: "wifi.slash")
                .font(.title3.weight(.medium))
                .foregroundStyle(OutdatedBadge.amber)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Can't fetch new data")
                        .font(.subheadline.weight(.semibold))
                    Text("Showing the last known result. Check your connection.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("offlineMessage")
                Button("Retry", action: retry)
                    .buttonStyle(.glass)
                    .controlSize(.small)
                    .accessibilityIdentifier("retryButton")
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(.white.opacity(0.06), in: .rect(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.1), lineWidth: 0.5))
    }
}

struct DataLabelStyle: LabelStyle {
    @ScaledMetric(relativeTo: .subheadline) private var iconWidth = 20.0

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            configuration.icon
                .frame(width: iconWidth)
                .foregroundStyle(.secondary)
            configuration.title
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - States without a result

private struct StatusView<Actions: View>: View {
    let symbol: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var showsProgress = false
    @ViewBuilder var actions: Actions

    var body: some View {
        // Scrolls rather than truncating when large Dynamic Type makes it taller than the screen.
        ScrollView {
            stack
                .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
        // Centred when it fits; taller content starts from the top.
        .defaultScrollAnchor(.center, for: .alignment)
    }

    private var stack: some View {
        VStack(spacing: 16) {
            Image(systemName: symbol)
                .font(.system(size: 52, weight: .light))
                .foregroundStyle(.white.opacity(0.85))
                .symbolEffect(.pulse, options: .repeat(.continuous), isActive: showsProgress)
                .accessibilityHidden(true)
            Text(title)
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            actions
                .padding(.top, 8)
        }
        .padding(32)
        .frame(maxWidth: 420)
        .accessibilityElement(children: .contain)
    }
}

extension StatusView where Actions == EmptyView {
    init(symbol: String, title: LocalizedStringKey, message: LocalizedStringKey, showsProgress: Bool = false) {
        self.init(symbol: symbol, title: title, message: message, showsProgress: showsProgress) { EmptyView() }
    }
}

private struct OpenSettingsButton: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        Button("Open Settings") {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
        }
        .buttonStyle(.glass)
    }
}
