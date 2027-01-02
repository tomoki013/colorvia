import SwiftUI

/// A point normalized to the unit square its map was projected into.
struct MapPoint: Codable, Hashable, Sendable {
  let x: Double
  let y: Double
}

/// One fillable area of a map: a country on the world map, or a region on a
/// regional map.
struct MapShape: Codable, Identifiable, Hashable, Sendable {
  var id: String { code }
  let code: String
  let polygons: [[MapPoint]]

  func path(in rect: CGRect) -> Path {
    Path { path in
      for polygon in polygons where polygon.count > 2 {
        path.addLines(
          polygon.map { point in
            CGPoint(x: rect.minX + point.x * rect.width, y: rect.minY + point.y * rect.height)
          })
        path.closeSubpath()
      }
    }
  }
}

/// How a map's unit square is fitted into the space it is drawn in.
enum MapProjection: Equatable, Sendable {
  case world
  case regional

  /// Width divided by height.
  private var aspectRatio: CGFloat {
    switch self {
    case .world: 2.05
    case .regional: 1
    }
  }

  func rect(in size: CGSize, fill: CGFloat) -> CGRect {
    let width: CGFloat
    switch self {
    case .world: width = min(size.width * fill, size.height * aspectRatio)
    case .regional: width = min(size.width, size.height) * fill
    }
    let height = width / aspectRatio
    return CGRect(
      x: (size.width - width) / 2,
      y: (size.height - height) / 2,
      width: width,
      height: height
    )
  }
}

enum WorldMapStore {
  static func load() async throws -> [MapShape] {
    try await BundledJSON.load(resourceName: "world-map")
  }
}
