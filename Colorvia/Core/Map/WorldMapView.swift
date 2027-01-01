import SwiftUI

struct WorldMapView: View {
  let countries: [MapShape]
  let visitedCodes: Set<String>
  var compact = false
  var visitedColor = ColorviaTheme.accent

  var body: some View {
    ZoomableMap(
      compact: compact,
      accessibilityLabel: L10n.text("map.accessibility_label"),
      accessibilityValue: L10n.visitedMapValue(visitedCodes.count)
    ) {
      MapCanvas(
        shapes: countries,
        visitedCodes: visitedCodes,
        projection: .world,
        fill: 0.96,
        visitedColor: visitedColor,
        landColor: ColorviaTheme.land,
        borderColor: ColorviaTheme.border.opacity(0.72),
        borderWidth: compact ? 0.25 : 0.45
      )
      .equatable()
    }
  }
}
