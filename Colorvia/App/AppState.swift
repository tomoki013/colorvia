import Foundation
import Observation

@MainActor
@Observable
final class AppState {
  private(set) var countries: [Country] = []
  private(set) var mapCountries: [MapShape] = []
  private(set) var subdivisionsByCountry: [String: [AdministrativeSubdivision]] = [:]
  private(set) var subdivisionGeometryByCountry: [String: [MapShape]] = [:]
  private(set) var visitedCodes: Set<String> = []
  private(set) var visitedSubdivisionCodesByCountry: [String: Set<String>] = [:]
  private(set) var isLoading = true
  var hasCompletedOnboarding: Bool
  var appearance: AppearancePreference
  /// The colour the person picked, kept even while it is locked so that a
  /// purchase restored later brings their choice back.
  private(set) var selectedMapColor: MapColorPreference
  /// Set from the Remove Ads entitlement. The supporter colours are part of
  /// that one-time purchase, not a separate product.
  private(set) var arePremiumColorsUnlocked = false
  var lastError: String?

  private let repository: any VisitStateRepository
  private let defaults: UserDefaults
  /// False until the saved visits have been read. While it is, nothing is
  /// written: saving the empty starting state would erase records that are
  /// still on disk but could not be read this time.
  private var canPersist = false
  private var countryVisitStatesByCode: [String: CountryVisitState] = [:]
  private var regionVisitStatesByCountry: [String: [String: RegionVisitState]] = [:]

  init(
    defaults: UserDefaults = .standard,
    repository: any VisitStateRepository = FileVisitStateRepository()
  ) {
    self.defaults = defaults
    self.repository = repository
    hasCompletedOnboarding = defaults.bool(forKey: PreferenceKeys.onboardingCompleted)
    appearance =
      AppearancePreference(rawValue: defaults.string(forKey: PreferenceKeys.appearance) ?? "")
      ?? .system
    selectedMapColor =
      MapColorPreference(rawValue: defaults.string(forKey: PreferenceKeys.mapColor) ?? "")
      ?? .teal
  }

  func load() async {
    async let visitData = repository.loadData()
    do {
      async let loadedCountries = CountryCatalog.load()
      async let loadedMap = WorldMapStore.load()
      async let loadedSubdivisions = Self.loadSubdivisionResources()
      countries = try await loadedCountries
      mapCountries = try await loadedMap
      (subdivisionsByCountry, subdivisionGeometryByCountry) = try await loadedSubdivisions
    } catch {
      lastError = error.localizedDescription
    }
    do {
      apply(try await visitData)
      canPersist = true
    } catch {
      lastError = error.localizedDescription
    }
    isLoading = false
  }

  private func apply(_ data: VisitData) {
    countryVisitStatesByCode = Dictionary(
      data.countryStates.map { ($0.countryCode, $0) },
      uniquingKeysWith: { $0.updatedAt >= $1.updatedAt ? $0 : $1 }
    )
    visitedCodes = Set(countryVisitStatesByCode.values.filter(\.isVisited).map(\.countryCode))
    for country in countries where countryVisitStatesByCode[country.id] == nil {
      countryVisitStatesByCode[country.id] = CountryVisitState(
        countryCode: country.id,
        isVisited: false,
        updatedAt: .distantPast
      )
    }
    regionVisitStatesByCountry = Dictionary(
      grouping: data.regionStates,
      by: \.countryCode
    ).mapValues { states in
      Dictionary(
        states.map { ($0.regionID, $0) },
        uniquingKeysWith: { $0.updatedAt >= $1.updatedAt ? $0 : $1 }
      )
    }
    rebuildVisitedSubdivisionCodes()
  }

  func completeOnboarding(with codes: Set<String>) async {
    visitedCodes = codes
    let now = Date()
    for country in countries {
      countryVisitStatesByCode[country.id] = CountryVisitState(
        countryCode: country.id,
        isVisited: codes.contains(country.id),
        updatedAt: now
      )
    }
    hasCompletedOnboarding = true
    defaults.set(true, forKey: PreferenceKeys.onboardingCompleted)
    await persist()
  }

  func setVisited(_ visited: Bool, countryCode: String) async {
    guard visitedCodes.contains(countryCode) != visited else { return }
    countryVisitStatesByCode[countryCode] = CountryVisitState(
      countryCode: countryCode,
      isVisited: visited,
      updatedAt: Date()
    )
    if visited {
      visitedCodes.insert(countryCode)
    } else {
      visitedCodes.remove(countryCode)
      clearVisitedRegions(countryCode: countryCode, updatedAt: Date())
    }
    await persist()
  }

  func replaceVisitedSubdivisions(countryCode: String, with codes: Set<String>) async {
    guard visitedCodes.contains(countryCode) else { return }
    let validCodes = Set(subdivisionsByCountry[countryCode, default: []].map(\.id))
    updateRegionSelection(countryCode: countryCode, selection: codes, validCodes: validCodes)
    await persist()
  }

  func replaceVisitedCountries(with codes: Set<String>) async {
    let now = Date()
    for countryCode in visitedCodes.symmetricDifference(codes) {
      countryVisitStatesByCode[countryCode] = CountryVisitState(
        countryCode: countryCode,
        isVisited: codes.contains(countryCode),
        updatedAt: now
      )
    }
    visitedCodes = codes
    for countryCode in Array(visitedSubdivisionCodesByCountry.keys)
    where !codes.contains(countryCode) {
      clearVisitedRegions(countryCode: countryCode, updatedAt: now)
    }
    await persist()
  }

  func resetAllData() async {
    visitedCodes.removeAll()
    visitedSubdivisionCodesByCountry.removeAll()
    countryVisitStatesByCode.removeAll()
    regionVisitStatesByCountry.removeAll()
    hasCompletedOnboarding = false
    defaults.set(false, forKey: PreferenceKeys.onboardingCompleted)
    do {
      try await repository.resetData()
      canPersist = true
    } catch {
      lastError = error.localizedDescription
    }
  }

  func exportedVisitData() throws -> Data {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return try encoder.encode(currentVisitData())
  }

  func importVisitData(
    _ data: Data,
    repairUnvisitedParents: Bool? = nil
  ) async throws {
    let decoded = try FileVisitStateRepository.decode(data)
    let validCountryCodes = Set(countries.map(\.id))
    let validSubdivisionCodes = subdivisionsByCountry.mapValues { Set($0.map(\.id)) }

    var importedCountryCodes = Set(
      decoded.countryStates
        .filter { $0.isVisited && validCountryCodes.contains($0.countryCode) }
        .map(\.countryCode)
    )
    let validImportedRegionStates = decoded.regionStates.filter {
      validSubdivisionCodes[$0.countryCode]?.contains($0.regionID) == true
    }
    let orphanedParents = Set(
      validImportedRegionStates.lazy
        .filter(\.isVisited)
        .map(\.countryCode)
        .filter { !importedCountryCodes.contains($0) }
    )
    if !orphanedParents.isEmpty, repairUnvisitedParents == nil {
      throw VisitDataImportError.unvisitedParentCountries(orphanedParents.sorted())
    }
    if repairUnvisitedParents == true {
      importedCountryCodes.formUnion(orphanedParents)
    }

    let now = Date()
    let importedUpdatedAt = Dictionary(
      decoded.countryStates.map { ($0.countryCode, $0.updatedAt) },
      uniquingKeysWith: max
    )
    visitedCodes = importedCountryCodes
    countryVisitStatesByCode = Dictionary(
      uniqueKeysWithValues: countries.map { country in
        let isVisited = importedCountryCodes.contains(country.id)
        return (
          country.id,
          CountryVisitState(
            countryCode: country.id,
            isVisited: isVisited,
            updatedAt: importedUpdatedAt[country.id] ?? now
          )
        )
      }
    )
    regionVisitStatesByCountry.removeAll()
    for state in validImportedRegionStates {
      guard
        importedCountryCodes.contains(state.countryCode)
      else { continue }
      regionVisitStatesByCountry[state.countryCode, default: [:]][state.regionID] = state
    }
    rebuildVisitedSubdivisionCodes()
    // An import deliberately replaces whatever was there.
    canPersist = true
    await persist()
  }

  func setAppearance(_ appearance: AppearancePreference) {
    self.appearance = appearance
    defaults.set(appearance.rawValue, forKey: PreferenceKeys.appearance)
  }

  /// The colour the maps are actually drawn in. A supporter colour whose
  /// entitlement is gone (refund, another Apple Account) falls back to the
  /// default rather than staying unlocked.
  var mapColor: MapColorPreference {
    canUse(selectedMapColor) ? selectedMapColor : .teal
  }

  func canUse(_ mapColor: MapColorPreference) -> Bool {
    !mapColor.isPremium || arePremiumColorsUnlocked
  }

  /// Returns false, and changes nothing, for a supporter colour that is still
  /// locked, so the caller can offer the purchase instead.
  @discardableResult
  func setMapColor(_ mapColor: MapColorPreference) -> Bool {
    guard canUse(mapColor) else { return false }
    selectedMapColor = mapColor
    defaults.set(mapColor.rawValue, forKey: PreferenceKeys.mapColor)
    return true
  }

  func setPremiumColorsUnlocked(_ unlocked: Bool) {
    arePremiumColorsUnlocked = unlocked
  }

  /// The countries counted towards "how much of the world": 193 UN members
  /// and 2 observers, the ones marked `isProgressEligible` in the catalog.
  nonisolated static let worldCountryCount = 195

  var visitedCountryCount: Int {
    countries.lazy.filter { $0.isProgressEligible && self.visitedCodes.contains($0.id) }.count
  }

  var worldPercentage: Double {
    Double(visitedCountryCount) / Double(Self.worldCountryCount) * 100
  }

  func visitedSubdivisionCodes(countryCode: String) -> Set<String> {
    visitedSubdivisionCodesByCountry[countryCode] ?? []
  }

  func visitedSubdivisionCount(countryCode: String) -> Int {
    visitedSubdivisionCodes(countryCode: countryCode).count
  }

  func subdivisionPercentage(countryCode: String) -> Double {
    guard
      let total = CountrySubdivisionRegistry.definition(for: countryCode)?.totalCount,
      total > 0
    else { return 0 }
    return Double(visitedSubdivisionCount(countryCode: countryCode)) / Double(total) * 100
  }

  /// Visits per named group (Kantō, Wallonia, …) in map order.
  /// Empty for countries whose regions are not grouped, or form one group.
  func subdivisionGroupProgress(countryCode: String) -> [SubdivisionGroupProgress] {
    let visited = visitedSubdivisionCodes(countryCode: countryCode)
    var groups: [SubdivisionGroupProgress] = []
    var indexByCode: [String: Int] = [:]
    for subdivision in subdivisionsByCountry[countryCode, default: []]
    where !subdivision.groupCode.isEmpty {
      let index: Int
      if let known = indexByCode[subdivision.groupCode] {
        index = known
      } else {
        index = groups.count
        indexByCode[subdivision.groupCode] = index
        groups.append(
          SubdivisionGroupProgress(
            code: subdivision.groupCode,
            name: subdivision.localizedGroupName
          )
        )
      }
      groups[index].total += 1
      if visited.contains(subdivision.id) { groups[index].visited += 1 }
    }
    return groups.count > 1 ? groups : []
  }

  func visitedCount(in continent: Continent) -> Int {
    countries.lazy.filter { $0.continent == continent && self.visitedCodes.contains($0.id) }.count
  }

  private func persist() async {
    guard canPersist else { return }
    do {
      try await repository.saveData(currentVisitData())
    } catch {
      lastError = error.localizedDescription
    }
  }

  private func currentVisitData() -> VisitData {
    return VisitData(
      countryStates: countryVisitStatesByCode.values.sorted { $0.countryCode < $1.countryCode },
      regionStates: regionVisitStatesByCountry.values
        .flatMap(\.values)
        .sorted {
          ($0.countryCode, $0.regionID) < ($1.countryCode, $1.regionID)
        }
    )
  }

  private func updateRegionSelection(
    countryCode: String,
    selection: Set<String>,
    validCodes: Set<String>
  ) {
    let selection = selection.intersection(validCodes)
    let current = visitedSubdivisionCodes(countryCode: countryCode)
    let now = Date()
    for regionID in current.symmetricDifference(selection) {
      regionVisitStatesByCountry[countryCode, default: [:]][regionID] = RegionVisitState(
        countryCode: countryCode,
        regionID: regionID,
        isVisited: selection.contains(regionID),
        updatedAt: now
      )
    }
    visitedSubdivisionCodesByCountry[countryCode] = selection
  }

  private func clearVisitedRegions(countryCode: String, updatedAt: Date) {
    for regionID in visitedSubdivisionCodes(countryCode: countryCode) {
      regionVisitStatesByCountry[countryCode, default: [:]][regionID] = RegionVisitState(
        countryCode: countryCode,
        regionID: regionID,
        isVisited: false,
        updatedAt: updatedAt
      )
    }
    visitedSubdivisionCodesByCountry.removeValue(forKey: countryCode)
  }

  private func rebuildVisitedSubdivisionCodes() {
    visitedSubdivisionCodesByCountry = regionVisitStatesByCountry.reduce(into: [:]) {
      result, entry in
      let visited = Set(entry.value.values.filter(\.isVisited).map(\.regionID))
      if !visited.isEmpty, visitedCodes.contains(entry.key) {
        result[entry.key] = visited
      }
    }
  }

  nonisolated private static func loadSubdivisionResources() async throws -> (
    catalogs: [String: [AdministrativeSubdivision]],
    geometries: [String: [MapShape]]
  ) {
    try await withThrowingTaskGroup(
      of: (String, [AdministrativeSubdivision], [MapShape]).self
    ) { group in
      for definition in CountrySubdivisionRegistry.definitions {
        group.addTask {
          async let catalog = AdministrativeSubdivisionStore.loadCatalog(for: definition)
          async let geometry = AdministrativeSubdivisionStore.loadGeometry(
            resourceName: definition.geometryResourceName
          )
          return (definition.countryCode, try await catalog, try await geometry)
        }
      }
      var catalogs: [String: [AdministrativeSubdivision]] = [:]
      var geometries: [String: [MapShape]] = [:]
      for try await (countryCode, catalog, geometry) in group {
        catalogs[countryCode] = catalog
        geometries[countryCode] = geometry
      }
      return (catalogs, geometries)
    }
  }
}

struct SubdivisionGroupProgress: Identifiable, Equatable, Sendable {
  var id: String { code }
  let code: String
  let name: String
  var visited = 0
  var total = 0
}

enum VisitDataImportError: LocalizedError, Equatable {
  case unvisitedParentCountries([String])

  var errorDescription: String? {
    switch self {
    case .unvisitedParentCountries(let codes):
      "\(L10n.text("settings.import_parent_title")) \(codes.joined(separator: ", "))"
    }
  }
}
