import Foundation

struct FranceDepartment: Identifiable, Codable, Hashable, Sendable {
  let id: String
  let code: String
  let nativeName: String
  let localizedNames: [String: String]?
  let groupCode: String
  let groupName: String
  let displayOrder: Int
}

enum FranceDepartmentStore {
  static func load() async throws -> [FranceDepartment] {
    try await BundledJSON.load(resourceName: "france-departments")
  }
}

extension FranceDepartment {
  var recordableRegion: RecordableRegion {
    RecordableRegion(
      id: id,
      countryCode: "FR",
      code: code,
      nativeName: nativeName,
      localizedNames: localizedNames ?? ["en": nativeName, "fr": nativeName],
      sourceUnitIDs: [id],
      groupCode: groupCode,
      localizedGroupNames: ["en": groupName, "fr": groupName],
      displayOrder: displayOrder,
      semanticType: .administrative
    )
  }
}
