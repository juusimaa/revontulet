import Foundation

/// How the main screen arranges the chance and the map. The window's width decides, never the
/// device or its orientation: iPad windows, and an iPhone app on iPad or mirrored on a Mac, can be
/// any size (specs/005-ipad-support).
enum MainScreenLayout: Equatable {
    /// One page at a time, with a swipe between them.
    case pages
    /// The chance on the left and the map on the right.
    case sideBySide

    /// From here each half is at least as wide as an iPhone screen.
    static let sideBySideMinimumWidth: CGFloat = 800
    /// The widest a page's content grows; the rest of a wider page is margin.
    static let maximumContentWidth: CGFloat = 600

    /// At accessibility text sizes the text needs the full width, so the pages stay apart.
    init(width: CGFloat, isAccessibilitySize: Bool) {
        self = width >= Self.sideBySideMinimumWidth && !isAccessibilitySize ? .sideBySide : .pages
    }
}
