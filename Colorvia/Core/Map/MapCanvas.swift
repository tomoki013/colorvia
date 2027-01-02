import SwiftUI

/// Draws a map's shapes. Equatable, and used with `.equatable()`, so panning
/// and zooming transform the finished drawing instead of rebuilding every
/// border on each gesture frame.
struct MapCanvas: View, Equatable {
  let shapes: [MapShape]
  let visitedCodes: Set<String>
  let projection: MapProjection
  let fill: CGFloat
  let visitedColor: Color
  let landColor: Color
  let borderColor: Color
  let borderWidth: CGFloat

  var body: some View {
    Canvas { context, size in
      let rect = projection.rect(in: size, fill: fill)
      for shape in shapes {
        let path = shape.path(in: rect)
        context.fill(
          path,
          with: .color(visitedCodes.contains(shape.code) ? visitedColor : landColor)
        )
        context.stroke(path, with: .color(borderColor), lineWidth: borderWidth)
      }
    }
  }
}
