import SwiftUI

struct SupportedRegionsView: View {
  @Environment(AppState.self) private var appState

  var body: some View {
    List {
      Section {
        ForEach(CountrySubdivisionRegistry.definitions, id: \.countryCode) { definition in
          HStack(spacing: 12) {
            Text(country(for: definition.countryCode)?.flag ?? "🗺️")
              .font(.title2)
            VStack(alignment: .leading, spacing: 2) {
              Text(country(for: definition.countryCode)?.localizedName ?? definition.countryCode)
              Text(
                localizedLegalText(
                  english: "\(definition.totalCount) regions",
                  japanese: "\(definition.totalCount)地域"
                )
              )
              .font(.caption)
              .foregroundStyle(ColorviaTheme.secondaryInk)
            }
          }
        }
      } footer: {
        Text(
          localizedLegalText(
            english:
              "All countries can be recorded on the world map. The countries above also include offline regional maps and place search.",
            japanese: "世界地図ではすべての国を記録できます。上記の国では、オフラインの国内地域地図と地名検索も利用できます。"
          )
        )
      }
    }
    .scrollContentBackground(.hidden)
    .background(ColorviaTheme.background)
    .navigationTitle(
      localizedLegalText(english: "Supported regions", japanese: "対応地域一覧")
    )
    .navigationBarTitleDisplayMode(.inline)
  }

  private func country(for code: String) -> Country? {
    appState.countries.first { $0.id == code }
  }
}
