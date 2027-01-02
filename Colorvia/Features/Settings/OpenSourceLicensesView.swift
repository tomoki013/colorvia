import SwiftUI

struct OpenSourceLicensesView: View {
  var body: some View {
    List {
      Section("Natural Earth") {
        Text(L10n.text("settings.natural_earth_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(string: "https://www.naturalearthdata.com/")!
        )
      }
      Section("Insee COG 2026") {
        Text(L10n.text("settings.insee_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(string: "https://www.insee.fr/fr/information/8740222")!
        )
      }
      Section("Geolonia Japanese Addresses") {
        Text(L10n.text("settings.japan_address_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(string: "https://github.com/geolonia/japanese-addresses")!
        )
      }
      Section("GeoNames") {
        Text(L10n.text("settings.geonames_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(string: "https://www.geonames.org/")!
        )
      }
      Section("U.S. Census Bureau") {
        Text(L10n.text("settings.us_census_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(
            string:
              "https://www.census.gov/geographies/mapping-files/time-series/geo/cartographic-boundary.html"
          )!
        )
      }
      Section("Singapore URA") {
        Text(L10n.text("settings.singapore_ura_description"))
          .font(.subheadline)
          .foregroundStyle(ColorviaTheme.secondaryInk)
        Link(
          L10n.text("settings.view_source"),
          destination: URL(
            string: "https://data.gov.sg/datasets/d_4765db0e87b9c86336792efe8a1f7a66/view"
          )!
        )
      }
    }
    .scrollContentBackground(.hidden)
    .background(ColorviaTheme.background)
    .navigationTitle(L10n.text("settings.licenses"))
    .navigationBarTitleDisplayMode(.inline)
  }
}
