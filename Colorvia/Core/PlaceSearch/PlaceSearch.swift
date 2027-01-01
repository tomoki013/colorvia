import Foundation

struct PlaceSearchAlias: Identifiable, Codable, Hashable, Sendable {
  let id: String
  let countryCode: String
  let targetRegionIDs: [String]
  let displayName: String
  let localizedDisplayNames: [String: String]
  let normalizedTerms: [String]
  let type: PlaceAliasType
  let priority: Int
  /// Prepared once at load so a search doesn't rebuild every term's variants.
  let searchTerms: [PlaceSearchTerm]

  var subdivisionCode: String {
    targetRegionIDs.first ?? ""
  }

  var localizedDisplayName: String {
    L10n.localizedValue(in: localizedDisplayNames) ?? displayName
  }

  private enum CodingKeys: String, CodingKey {
    case id, countryCode, targetRegionIDs, subdivisionCode
    case displayName, nativeDisplayName, localizedDisplayNames, normalizedTerms, type, priority
  }

  init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(String.self, forKey: .id)
    countryCode = try container.decode(String.self, forKey: .countryCode)
    if let targets = try container.decodeIfPresent([String].self, forKey: .targetRegionIDs) {
      targetRegionIDs = targets
    } else {
      targetRegionIDs = [try container.decode(String.self, forKey: .subdivisionCode)]
    }
    displayName =
      try container.decodeIfPresent(String.self, forKey: .nativeDisplayName)
      ?? container.decode(String.self, forKey: .displayName)
    localizedDisplayNames =
      try container.decodeIfPresent([String: String].self, forKey: .localizedDisplayNames) ?? [:]
    normalizedTerms = try container.decode([String].self, forKey: .normalizedTerms)
    searchTerms = normalizedTerms.map(PlaceSearchTerm.init)
    type = try container.decode(PlaceAliasType.self, forKey: .type)
    priority = try container.decode(Int.self, forKey: .priority)
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(id, forKey: .id)
    try container.encode(countryCode, forKey: .countryCode)
    try container.encode(targetRegionIDs, forKey: .targetRegionIDs)
    try container.encode(displayName, forKey: .nativeDisplayName)
    try container.encode(localizedDisplayNames, forKey: .localizedDisplayNames)
    try container.encode(normalizedTerms, forKey: .normalizedTerms)
    try container.encode(type, forKey: .type)
    try container.encode(priority, forKey: .priority)
  }
}

enum PlaceAliasType: String, Codable, Sendable {
  case region
  case subdivision
  case municipality
  case municipalWard
  case district
  case neighborhood
  case island
  case airport
  case commonName
  case touristArea
  case landmark
}

enum PlaceSearchNormalizer {
  static func normalize(_ value: String) -> String {
    let punctuationNormalized =
      value
      .replacingOccurrences(of: "’", with: "'")
      .replacingOccurrences(of: "‐", with: "-")
      .replacingOccurrences(of: "‑", with: "-")
      .replacingOccurrences(of: "–", with: "-")
      .replacingOccurrences(of: "—", with: "-")
      .replacingOccurrences(of: "œ", with: "oe")
      .replacingOccurrences(of: "Œ", with: "OE")
    let folded = punctuationNormalized.folding(
      options: [.caseInsensitive, .widthInsensitive, .diacriticInsensitive],
      locale: Locale(identifier: "en_US_POSIX")
    )
    let katakana =
      folded.applyingTransform(.hiraganaToKatakana, reverse: false) ?? folded
    return
      katakana
      .replacingOccurrences(of: "[-'・]", with: " ", options: .regularExpression)
      .replacingOccurrences(of: "[市区町村]$", with: "", options: .regularExpression)
      .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased()
      .replacingOccurrences(of: "ı", with: "i")
  }
}

/// A normalized term with the variants that make "new york" match "newyork" and
/// "コンピューター" match "コンピュータ". A variant is nil when it equals the text.
struct PlaceSearchTerm: Hashable, Sendable {
  private let text: SearchText
  private let withoutSpaces: SearchText?
  private let withoutLongVowels: SearchText?

  init(_ value: String) {
    text = SearchText(value)
    withoutSpaces =
      value.utf8.contains(UInt8(ascii: " ")) ? text.removing(" ") : nil
    withoutLongVowels = text.isASCII ? nil : text.removing("ー")
  }

  func score(for query: PlaceSearchTerm) -> Int? {
    var best = text.score(for: query.text)
    if query.withoutSpaces != nil || withoutSpaces != nil {
      let score = (withoutSpaces ?? text).score(for: query.withoutSpaces ?? query.text)
      best = max(best, score)
    }
    if query.withoutLongVowels != nil || withoutLongVowels != nil {
      let score = (withoutLongVowels ?? text).score(for: query.withoutLongVowels ?? query.text)
      best = max(best, score)
    }
    return best > 0 ? best : nil
  }
}

private struct SearchText: Hashable, Sendable {
  let value: String
  let isASCII: Bool

  init(_ value: String) {
    self.value = value
    isASCII = value.utf8.allSatisfy { $0 < 0x80 }
  }

  func removing(_ character: String) -> SearchText? {
    let stripped = value.replacingOccurrences(of: character, with: "")
    return stripped == value ? nil : SearchText(stripped)
  }

  /// Returns 0 when the query doesn't match.
  func score(for query: SearchText) -> Int {
    // Most terms are ASCII, where comparing bytes gives the same answer as comparing
    // characters and is far cheaper than a Unicode-aware substring search.
    if isASCII {
      return query.isASCII ? asciiScore(for: query) : 0
    }
    if value == query.value { return 1_000 }
    if value.hasPrefix(query.value) { return 700 }
    return value.contains(query.value) ? 400 : 0
  }

  private func asciiScore(for query: SearchText) -> Int {
    if value == query.value { return 1_000 }
    if value.hasPrefix(query.value) { return 700 }
    let found = value.utf8.withContiguousStorageIfAvailable { term in
      query.value.utf8.withContiguousStorageIfAvailable { needle in
        memmem(term.baseAddress!, term.count, needle.baseAddress!, needle.count) != nil
      }
    }
    return (found ?? nil) ?? value.contains(query.value) ? 400 : 0
  }
}

enum PlaceSearchService {
  static func bestMatches(
    query: String,
    aliases: [PlaceSearchAlias]
  ) -> [String: PlaceSearchAlias] {
    let normalizedQuery = PlaceSearchNormalizer.normalize(query)
    guard !normalizedQuery.isEmpty else { return [:] }
    // Composed form, so characters equivalent to ASCII ones take the ASCII path too.
    let queryTerm = PlaceSearchTerm(normalizedQuery.precomposedStringWithCanonicalMapping)

    var bestBySubdivision: [String: (alias: PlaceSearchAlias, score: Int)] = [:]
    for alias in aliases {
      guard
        let matchScore = alias.searchTerms.lazy.compactMap({ $0.score(for: queryTerm) }).max()
      else { continue }
      let totalScore = matchScore + alias.priority
      for regionID in alias.targetRegionIDs {
        if totalScore > bestBySubdivision[regionID]?.score ?? .min {
          bestBySubdivision[regionID] = (alias, totalScore)
        }
      }
    }
    return bestBySubdivision.mapValues(\.alias)
  }
}

enum PlaceSearchIndexStore {
  static func load(resourceName: String) async throws -> [PlaceSearchAlias] {
    try await BundledJSON.load(resourceName: resourceName)
  }
}
