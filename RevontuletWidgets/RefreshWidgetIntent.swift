import AppIntents

/// The widget's refresh button. Does nothing itself: WidgetKit reloads the timeline after `perform`, and the
/// provider fetches when the data is due (contracts/widget-refresh.md).
struct RefreshWidgetIntent: AppIntent {
    static let title: LocalizedStringResource = "Refresh"

    func perform() async throws -> some IntentResult { .result() }
}
