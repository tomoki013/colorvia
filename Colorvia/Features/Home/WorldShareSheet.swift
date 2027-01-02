import SwiftUI

struct WorldShareSheet: View {
  let countries: [MapShape]
  let visitedCodes: Set<String>
  let visitedCount: Int
  let visitedColor: Color

  var body: some View {
    PosterShareSheet(
      title: L10n.text("world_share.title"),
      fullPosterTitle: L10n.text("world_share.full_poster"),
      message: L10n.shareMessage(visitedCount)
    ) { variant in
      WorldPosterView(
        countries: countries,
        visitedCodes: visitedCodes,
        visitedCount: visitedCount,
        visitedColor: visitedColor,
        variant: variant
      )
    }
  }
}

private struct WorldPosterView: View {
  let countries: [MapShape]
  let visitedCodes: Set<String>
  let visitedCount: Int
  let visitedColor: Color
  let variant: PosterVariant

  private var titleText: String { "MY WORLD" }

  var body: some View {
    VStack(spacing: variant.isStory ? 48 : 24) {
      if !variant.isMapOnly {
        header
      }

      posterMap
        .frame(height: mapHeight)

      if variant.isMapOnly {
        Text("Colorvia")
          .font(.system(size: 17, weight: .semibold, design: .serif))
          .foregroundStyle(PosterPalette.secondaryInk)
      } else {
        stats
      }
    }
    .padding(.horizontal, variant.isStory ? 38 : 30)
    .padding(.vertical, variant.isStory ? 78 : 34)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(PosterPalette.paper)
    .foregroundStyle(PosterPalette.ink)
  }

  private var header: some View {
    VStack(spacing: 6) {
      Text(titleText)
        .font(.system(size: variant.isStory ? 38 : 30, weight: .bold, design: .rounded))
      Text("COLORVIA")
        .font(.system(size: 10, weight: .semibold, design: .rounded))
        .tracking(3)
        .foregroundStyle(PosterPalette.secondaryInk)
    }
  }

  private var stats: some View {
    VStack(spacing: 7) {
      Text(
        "\(visitedCount) / \(AppState.worldCountryCount) \(L10n.countryUnit(visitedCount).uppercased())"
      )
      .font(.system(size: 22, weight: .semibold, design: .rounded))
      .minimumScaleFactor(0.7)
      Text(
        (Double(visitedCount) / Double(AppState.worldCountryCount) * 100)
          .formatted(.number.precision(.fractionLength(1))) + "%"
      )
      .font(.system(size: 16, weight: .medium, design: .rounded))
      .foregroundStyle(PosterPalette.secondaryInk)
    }
  }

  private var posterMap: some View {
    MapCanvas(
      shapes: countries,
      visitedCodes: visitedCodes,
      projection: .world,
      fill: 0.94,
      visitedColor: visitedColor,
      landColor: PosterPalette.land,
      borderColor: .white.opacity(0.82),
      borderWidth: 0.45
    )
    .background(PosterPalette.sea)
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
  }

  private var mapHeight: CGFloat {
    if variant.isMapOnly { return variant.isStory ? 700 : 405 }
    return variant.isStory ? 480 : 285
  }
}
