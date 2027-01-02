import Foundation

enum AppRoute: Hashable {
  case countryDetail(countryCode: String)
  case subdivisionMap(countryCode: String)
}
