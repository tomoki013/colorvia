import Foundation

struct Prefecture: Identifiable, Codable, Hashable, Sendable {
  let id: String
  let englishName: String
  let japaneseName: String
  let region: JapanRegion
}

enum JapanRegion: String, Codable, CaseIterable, Sendable {
  case hokkaido
  case tohoku
  case kanto
  case chubu
  case kinki
  case chugoku
  case shikoku
  case kyushuOkinawa

  var localizedName: String {
    switch self {
    case .hokkaido: L10n.text("region.hokkaido")
    case .tohoku: L10n.text("region.tohoku")
    case .kanto: L10n.text("region.kanto")
    case .chubu: L10n.text("region.chubu")
    case .kinki: L10n.text("region.kinki")
    case .chugoku: L10n.text("region.chugoku")
    case .shikoku: L10n.text("region.shikoku")
    case .kyushuOkinawa: L10n.text("region.kyushu_okinawa")
    }
  }
}

enum PrefectureCatalog {
  static func load() async throws -> [Prefecture] {
    try await BundledJSON.load(resourceName: "prefectures")
  }
}

extension Prefecture {
  func recordableRegion(displayOrder: Int) -> RecordableRegion {
    RecordableRegion(
      id: id,
      countryCode: "JP",
      code: id.replacingOccurrences(of: "JP-", with: ""),
      nativeName: japaneseName,
      localizedNames: ["en": englishName, "ja": japaneseName],
      sourceUnitIDs: [id],
      groupCode: region.rawValue,
      // Already in the interface language, which "en" is the fallback for.
      localizedGroupNames: ["en": region.localizedName, "ja": region.localizedName],
      displayOrder: displayOrder,
      semanticType: .administrative
    )
  }
}
