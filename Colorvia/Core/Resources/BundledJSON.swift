import Foundation

/// Decodes the catalogs, geometry and search indexes that ship in the bundle.
enum BundledJSON {
  /// Nonisolated and async so large files are parsed off the main actor.
  static func load<Value: Decodable & Sendable>(
    _ type: Value.Type = Value.self,
    resourceName: String
  ) async throws -> Value {
    guard let url = Bundle.main.url(forResource: resourceName, withExtension: "json") else {
      throw CocoaError(.fileNoSuchFile)
    }
    return try JSONDecoder().decode(type, from: Data(contentsOf: url))
  }
}
