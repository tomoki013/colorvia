import SwiftUI

struct WorldStatisticsSheet: View {
  @Environment(AppState.self) private var appState
  @Binding var isExpanded: Bool
  let containerHeight: CGFloat

  var body: some View {
    StatisticsSheet(
      isExpanded: $isExpanded,
      containerHeight: containerHeight,
      count: .init(
        icon: "globe.asia.australia",
        value: "\(appState.visitedCountryCount)",
        suffix: L10n.countryUnit(appState.visitedCountryCount)
      ),
      percentage: .percentage(appState.worldPercentage)
    ) {
      if regionalMapCountries.isEmpty {
        Text(continentSummary)
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
          .lineLimit(1)
          .padding(.top, 18)
      } else {
        regionalMapShortcuts
          .padding(.top, 12)
      }
    } expanded: {
      expandedStatistics
    }
  }

  private var expandedStatistics: some View {
    VStack(spacing: 0) {
      HStack {
        Text(L10n.text("stats.title"))
          .font(.title3.weight(.semibold))
          .foregroundStyle(ColorviaTheme.ink)
        Spacer()
        Image(systemName: "chevron.down")
          .font(.caption.weight(.bold))
          .foregroundStyle(ColorviaTheme.secondaryInk)
      }
      .padding(.horizontal, 24)
      .padding(.top, 15)
      .padding(.bottom, 11)

      ScrollView {
        LazyVStack(spacing: 0) {
          StatisticsSheetCaption(text: L10n.text("stats.by_continent"))
          ForEach(Continent.allCases, id: \.self) { continent in
            StatisticsSheetRow(
              title: continent.localizedName,
              value: L10n.countryCount(appState.visitedCount(in: continent))
            )
          }

          Divider()
            .padding(.horizontal, 24)
            .padding(.vertical, 12)

          HStack {
            Text(L10n.text("stats.visited_countries"))
              .font(.headline)
            Spacer()
            Text(L10n.countryCount(visitedCountries.count))
              .font(.subheadline)
              .foregroundStyle(ColorviaTheme.secondaryInk)
          }
          .padding(.horizontal, 24)
          .padding(.bottom, 8)

          if visitedCountries.isEmpty {
            VStack(spacing: 8) {
              Image(systemName: "globe")
                .font(.title2)
              Text(L10n.text("stats.no_countries"))
                .font(.subheadline)
            }
            .foregroundStyle(ColorviaTheme.secondaryInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
          } else {
            ForEach(visitedCountries) { country in
              NavigationLink(value: AppRoute.countryDetail(countryCode: country.id)) {
                HStack(spacing: 13) {
                  Text(country.flag)
                    .font(.title2)
                    .frame(width: 34)
                  VStack(alignment: .leading, spacing: 2) {
                    Text(country.localizedName)
                      .foregroundStyle(ColorviaTheme.ink)
                    if let status = regionalStatus(of: country) {
                      Text(status)
                        .font(.caption)
                        .foregroundStyle(ColorviaTheme.secondaryInk)
                    }
                  }
                  Spacer()
                  Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(ColorviaTheme.secondaryInk)
                }
                .contentShape(Rectangle())
              }
              .buttonStyle(.plain)
              .padding(.horizontal, 24)
              .padding(.vertical, 11)

              Divider().padding(.leading, 24)
            }
          }
        }
      }
      .scrollIndicators(.hidden)
    }
  }

  private func regionalStatus(of country: Country) -> String? {
    guard let definition = CountrySubdivisionRegistry.definition(for: country.id) else {
      return nil
    }
    let count = appState.visitedSubdivisionCount(countryCode: country.id)
    return switch country.id {
    case "JP": L10n.japanRowStatus(isVisited: true, prefectureCount: count)
    case "FR": L10n.franceRowStatus(isVisited: true, departmentCount: count)
    default:
      L10n.subdivisionRowStatus(isVisited: true, count: count, total: definition.totalCount)
    }
  }

  /// Regional maps are Colorvia's deepest feature, and used to sit four taps
  /// down behind the expanded sheet. Once a supported country is visited its
  /// map is one tap from home.
  private var regionalMapShortcuts: some View {
    ScrollView(.horizontal) {
      HStack(spacing: 8) {
        ForEach(regionalMapCountries) { country in
          let total = CountrySubdivisionRegistry.definition(for: country.id)?.totalCount ?? 0
          NavigationLink(value: AppRoute.subdivisionMap(countryCode: country.id)) {
            HStack(spacing: 6) {
              Text(country.flag)
              Text(
                verbatim:
                  "\(appState.visitedSubdivisionCount(countryCode: country.id))/\(total)"
              )
              .font(.subheadline.monospacedDigit())
              .foregroundStyle(ColorviaTheme.ink)
              Image(systemName: "chevron.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(ColorviaTheme.secondaryInk)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(ColorviaTheme.sea, in: Capsule())
          }
          .buttonStyle(.plain)
          .accessibilityLabel(L10n.openRegionalMap(country.localizedName))
        }
      }
      .padding(.horizontal, 22)
    }
    .scrollIndicators(.hidden)
    .accessibilityLabel(L10n.text("home.regional_maps"))
    .accessibilityIdentifier("regional-map-shortcuts")
  }

  private var regionalMapCountries: [Country] {
    visitedCountries.filter { CountrySubdivisionRegistry.definition(for: $0.id) != nil }
  }

  private var continentSummary: String {
    let entries = Continent.allCases
      .map { ($0, appState.visitedCount(in: $0)) }
      .filter { $0.1 > 0 }
      .prefix(2)
    if entries.isEmpty { return L10n.text("stats.swipe_up") }
    return entries.map { "\($0.0.localizedName) \($0.1)" }.joined(separator: "  /  ")
  }

  private var visitedCountries: [Country] {
    appState.countries
      .filter { appState.visitedCodes.contains($0.id) }
      .sorted {
        $0.localizedName.localizedStandardCompare($1.localizedName) == .orderedAscending
      }
  }
}
