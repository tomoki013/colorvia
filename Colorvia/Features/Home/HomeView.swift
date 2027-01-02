import SwiftUI

struct HomeView: View {
  @Environment(AppState.self) private var appState
  @State private var path: [AppRoute] = []
  @State private var showingPicker = false
  @State private var showingSettings = false
  @State private var showingShareSheet = false
  @State private var isStatisticsExpanded = false

  var body: some View {
    NavigationStack(path: $path) {
      GeometryReader { proxy in
        ZStack(alignment: .bottomTrailing) {
          VStack(spacing: 0) {
            header

            WorldMapView(
              countries: appState.mapCountries,
              visitedCodes: appState.visitedCodes,
              visitedColor: appState.mapColor.color
            )
            .padding(.horizontal, 14)
            .padding(.top, 6)
            .padding(.bottom, StatisticsSheetMetrics.collapsedHeight - 22)
            .accessibilityIdentifier("world-map")
          }

          if !isStatisticsExpanded {
            FloatingAddButton(accessibilityLabel: L10n.text("home.add_country")) {
              showingPicker = true
            }
            .accessibilityIdentifier("add-country-button")
            .transition(.scale(scale: 0.8).combined(with: .opacity))
          }

          WorldStatisticsSheet(
            isExpanded: $isStatisticsExpanded,
            containerHeight: proxy.size.height
          )
        }
      }
      .background(ColorviaTheme.background.ignoresSafeArea())
      .bottomBannerAd()
      .task {
        guard let code = ScreenshotMode.subdivisionCountryCode else { return }
        // HomeView can appear before the app-level ScreenshotMode.apply(to:)
        // task finishes seeding visitedCodes; without this the destination's
        // `visitedCodes.contains(countryCode)` guard fails and we'd land on
        // SubdivisionCountryDetailView instead of the actual map screen.
        try? await Task.sleep(for: .milliseconds(300))
        path = [.subdivisionMap(countryCode: code)]
      }
      .navigationDestination(for: AppRoute.self) { route in
        switch route {
        case .countryDetail(let countryCode):
          if let definition = CountrySubdivisionRegistry.definition(for: countryCode) {
            SubdivisionCountryDetailView(definition: definition)
          } else {
            CountryDetailView(countryCode: countryCode)
          }
        case .subdivisionMap(let countryCode):
          if let definition = CountrySubdivisionRegistry.definition(for: countryCode) {
            if appState.visitedCodes.contains(countryCode) {
              SubdivisionMapScreen(definition: definition)
            } else {
              SubdivisionCountryDetailView(definition: definition)
            }
          }
        }
      }
    }
    .sheet(isPresented: $showingPicker) {
      CountryPickerView(initialSelection: appState.visitedCodes) { selection in
        Task {
          await appState.replaceVisitedCountries(with: selection)
        }
      }
    }
    .sheet(isPresented: $showingSettings) { SettingsView() }
    .sheet(isPresented: $showingShareSheet) {
      WorldShareSheet(
        countries: appState.mapCountries,
        visitedCodes: appState.visitedCodes,
        visitedCount: appState.visitedCountryCount,
        visitedColor: appState.mapColor.color
      )
    }
  }

  private var header: some View {
    HStack(spacing: 0) {
      Text("Colorvia")
        .font(ColorviaTheme.logoFont(size: 34))
        .foregroundStyle(ColorviaTheme.ink)

      Spacer(minLength: 18)

      HStack(spacing: 12) {
        Button {
          showingShareSheet = true
        } label: {
          Image(systemName: "square.and.arrow.up")
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(L10n.text("common.share"))

        Button {
          showingSettings = true
        } label: {
          Image(systemName: "gearshape")
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(L10n.text("settings.title"))
        .accessibilityIdentifier("settings-button")
      }
      .font(.system(size: 23, weight: .regular))
    }
    .foregroundStyle(ColorviaTheme.ink)
    .padding(.leading, 24)
    .padding(.trailing, 16)
    .padding(.top, 8)
  }
}
