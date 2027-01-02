import SwiftUI

/// The regional map of any country in `CountryRegionSchemeRegistry`.
struct SubdivisionMapView: View {
  let subdivisions: [MapShape]
  let visitedCodes: Set<String>
  var compact = false
  var visitedColor = ColorviaTheme.accent

  var body: some View {
    ZoomableMap(
      compact: compact,
      accessibilityLabel: L10n.text("subdivision.map_accessibility"),
      accessibilityValue: L10n.regionCount(visitedCodes.count)
    ) {
      MapCanvas(
        shapes: subdivisions,
        visitedCodes: visitedCodes,
        projection: .regional,
        fill: 0.92,
        visitedColor: visitedColor,
        landColor: ColorviaTheme.land,
        borderColor: ColorviaTheme.border.opacity(0.78),
        borderWidth: compact ? 0.45 : 0.7
      )
      .equatable()
    }
  }
}
