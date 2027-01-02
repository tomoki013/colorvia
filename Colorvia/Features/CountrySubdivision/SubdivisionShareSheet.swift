import SwiftUI

struct SubdivisionShareSheet: View {
  let definition: CountrySubdivisionDefinition
  let geometry: [MapShape]
  let visitedCodes: Set<String>
  let visitedColor: Color

  var body: some View {
    PosterShareSheet(
      title: L10n.text("subdivision_share.title"),
      fullPosterTitle: L10n.text("subdivision_share.country_map"),
      message:
        "\(definition.localizedCountryName): \(visitedCodes.count) / \(definition.totalCount) · Colorvia"
    ) { variant in
      SubdivisionPosterView(
        definition: definition,
        geometry: geometry,
        visitedCodes: visitedCodes,
        visitedColor: visitedColor,
        variant: variant
      )
    }
  }
}

private struct SubdivisionPosterView: View {
  let definition: CountrySubdivisionDefinition
  let geometry: [MapShape]
  let visitedCodes: Set<String>
  let visitedColor: Color
  let variant: PosterVariant

  private var titleText: String {
    "MY \(englishCountryName.uppercased())"
  }

  private var countText: String {
    "\(visitedCodes.count) / \(definition.totalCount) \(definition.nativeUnitName.uppercased())"
  }

  private var percentageText: String {
    (Double(visitedCodes.count) / Double(definition.totalCount) * 100)
      .formatted(.number.precision(.fractionLength(1))) + "%"
  }

  var body: some View {
    VStack(spacing: variant.isStory ? 44 : 20) {
      if !variant.isMapOnly {
        header
      }

      posterMap
        .frame(height: mapHeight)

      if !variant.isMapOnly {
        stats
      } else {
        Text("Colorvia")
          .font(.system(size: 15, weight: .semibold, design: .serif))
          .foregroundStyle(PosterPalette.secondaryInk)
      }
    }
    .padding(.horizontal, 38)
    .padding(.vertical, variant.isStory ? 76 : 30)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(PosterPalette.paper)
    .foregroundStyle(PosterPalette.ink)
  }

  private var header: some View {
    VStack(spacing: 5) {
      Text(titleText)
        .font(.system(size: variant.isStory ? 34 : 27, weight: .bold, design: .rounded))
      Text("COLORVIA")
        .font(.system(size: 10, weight: .semibold, design: .rounded))
        .tracking(3)
        .foregroundStyle(PosterPalette.secondaryInk)
    }
  }

  private var stats: some View {
    VStack(spacing: 7) {
      Text(countText)
        .font(.system(size: 21, weight: .semibold, design: .rounded))
        .minimumScaleFactor(0.7)
      Text(percentageText)
        .font(.system(size: 15, weight: .medium, design: .rounded))
        .foregroundStyle(PosterPalette.secondaryInk)
    }
  }

  private var posterMap: some View {
    MapCanvas(
      shapes: geometry,
      visitedCodes: visitedCodes,
      projection: .regional,
      fill: 1,
      visitedColor: visitedColor,
      landColor: PosterPalette.land,
      borderColor: .white.opacity(0.9),
      borderWidth: 0.7
    )
    .background(PosterPalette.sea)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
  }

  private var mapHeight: CGFloat {
    if variant.isMapOnly { return variant.isStory ? 720 : 410 }
    return variant.isStory ? 540 : 330
  }

  private var englishCountryName: String {
    Locale(identifier: "en").localizedString(forRegionCode: definition.countryCode)
      ?? definition.countryCode
  }
}
