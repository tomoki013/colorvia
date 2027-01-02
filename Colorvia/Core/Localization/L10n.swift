import Foundation

enum L10n {
  static func text(_ key: String.LocalizationValue) -> String {
    String(localized: key)
  }

  /// Picks the entry for the interface language out of names bundled with the
  /// map data, which are keyed like Colorvia's own 11 languages.
  static func localizedValue(in values: [String: String], locale: Locale = .current) -> String? {
    let languageCode = locale.language.languageCode?.identifier ?? "en"
    return values[dataLanguageKey(for: locale)] ?? values[languageCode] ?? values["en"]
  }

  private static func dataLanguageKey(for locale: Locale) -> String {
    let language = locale.language
    switch language.languageCode?.identifier {
    case "zh": return language.script == .hanTraditional ? "zh-Hant" : "zh-Hans"
    case "pt": return "pt-BR"
    case let code?: return code
    case nil: return "en"
    }
  }

  static func regionCount(_ count: Int) -> String {
    "\(count.formatted()) \(text("unit.regions"))"
  }

  static func countryCount(_ count: Int) -> String {
    if count == 1 {
      return text("format.country_count_one")
    }
    return String(format: text("format.country_count"), locale: .current, count)
  }

  static func countryUnit(_ count: Int) -> String {
    count == 1 ? text("unit.country_one") : text("unit.countries")
  }

  static func selectedCount(_ count: Int) -> String {
    String(format: text("format.selected_count"), locale: .current, count)
  }

  static func visitedMapValue(_ count: Int) -> String {
    String(format: text("format.map_visited"), locale: .current, count)
  }

  static func openRegionalMap(_ countryName: String) -> String {
    String(format: text("format.open_regional_map"), locale: .current, countryName)
  }

  static func shareMessage(_ count: Int) -> String {
    String(format: text("format.share_message"), locale: .current, count)
  }

  static func visitedCountrySummary(_ count: Int) -> String {
    String(format: text("format.visited_country_summary"), locale: .current, count)
  }

  static func japanRowStatus(isVisited: Bool, prefectureCount: Int) -> String {
    String(
      format: text(
        isVisited ? "format.japan_row_visited" : "format.japan_row_unvisited"
      ),
      locale: .current,
      prefectureCount
    )
  }

  static func removeCountryPrompt(_ countryName: String) -> String {
    String(format: text("format.remove_country_prompt"), locale: .current, countryName)
  }

  static func placeMatchReason(_ placeName: String) -> String {
    String(format: text("format.place_match_reason"), locale: .current, placeName)
  }

  static func franceRowStatus(isVisited: Bool, departmentCount: Int) -> String {
    String(
      format: text(
        isVisited ? "format.france_row_visited" : "format.france_row_unvisited"
      ),
      locale: .current,
      departmentCount
    )
  }

  static func selectedSubdivisionCount(_ count: Int) -> String {
    String(format: text("format.selected_subdivision_count"), locale: .current, count)
  }

  static func subdivisionRowStatus(isVisited: Bool, count: Int, total: Int) -> String {
    String(
      format: text(
        isVisited ? "format.subdivision_row_visited" : "format.subdivision_row_unvisited"
      ),
      locale: .current,
      count,
      total
    )
  }

  static func removeSubdivisionMessage(_ count: Int) -> String {
    String(format: text("format.remove_subdivision_message"), locale: .current, count)
  }
}
