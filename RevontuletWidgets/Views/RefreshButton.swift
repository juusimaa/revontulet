import SwiftUI

/// The small and medium widgets' refresh button, top right across from the aurora glyph. The symbol is drawn
/// 16 pt square to line up with the glyph; the 44 pt tap area spills outside without moving the layout.
struct RefreshButton: View {
    var body: some View {
        Button(intent: RefreshWidgetIntent()) {
            Image(systemName: "arrow.clockwise")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.7))
                .frame(width: 16, height: 16)
                .padding(14)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(-14)
        .accessibilityLabel(Text("Refresh"))
    }
}
