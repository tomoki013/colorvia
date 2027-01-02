import SwiftUI

/// The round plus button floating between a map and its statistics sheet.
struct FloatingAddButton: View {
  let accessibilityLabel: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: "plus")
        .font(.system(size: 23, weight: .semibold))
        .foregroundStyle(.white)
        .frame(width: 58, height: 58)
        .background(ColorviaTheme.accentDeep, in: Circle())
        .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 1))
        .shadow(color: ColorviaTheme.ink.opacity(0.18), radius: 12, y: 6)
    }
    .accessibilityLabel(accessibilityLabel)
    .padding(.trailing, 25)
    .padding(.bottom, StatisticsSheetMetrics.collapsedHeight + 16)
  }
}
