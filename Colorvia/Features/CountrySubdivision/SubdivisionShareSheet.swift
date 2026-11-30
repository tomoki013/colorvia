import SwiftUI
import UIKit

struct SubdivisionShareSheet: View {
  @Environment(\.dismiss) private var dismiss
  let definition: CountrySubdivisionDefinition
  let geometry: [MapPrefecture]
  let visitedCodes: Set<String>
  let visitedColor: Color
  @State private var renderedImages: [SubdivisionPosterVariant: UIImage] = [:]
  @State private var sharePayload: ColorviaSharePayload?
  @State private var renderError: String?

  var body: some View {
    NavigationStack {
      List {
        Section(L10n.text("subdivision_share.country_map")) {
          shareRow(.countrySquare)
          shareRow(.countryStory)
        }
        Section(L10n.text("subdivision_share.map_only")) {
          shareRow(.mapSquare)
          shareRow(.mapStory)
        }
        Section {
          RemoveAdsOfferView(style: .compact)
        }
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
      }
      .navigationTitle(L10n.text("subdivision_share.title"))
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button {
            dismiss()
          } label: {
            Image(systemName: "xmark")
          }
          .accessibilityLabel(L10n.text("common.close"))
        }
      }
    }
    .presentationDetents([.medium, .large])
    .presentationDragIndicator(.visible)
    .task { renderPosters() }
    .sheet(item: $sharePayload) { payload in
      ColorviaActivityShareSheet(payload: payload)
        .presentationDetents([.large])
    }
    .alert(
      L10n.text("subdivision_share.title"),
      isPresented: Binding(
        get: { renderError != nil },
        set: { if !$0 { renderError = nil } }
      )
    ) {
      Button("OK", role: .cancel) {}
    } message: {
      Text(renderError ?? "")
    }
  }

  @ViewBuilder
  private func shareRow(_ variant: SubdivisionPosterVariant) -> some View {
    if let image = renderedImages[variant] {
      Button {
        sharePayload = ColorviaSharePayload(
          image: image,
          message:
            "\(definition.localizedCountryName): \(visitedCodes.count) / \(definition.totalCount) · Colorvia"
        )
      } label: {
        Label {
          VStack(alignment: .leading, spacing: 3) {
            Text(variant.isStory ? "1080 × 1920" : "1080 × 1080")
            Text(
              variant.isStory
                ? L10n.text("subdivision_share.story") : L10n.text("subdivision_share.square")
            )
            .font(.caption)
            .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: variant.isStory ? "rectangle.portrait" : "square")
        }
      }
    } else {
      HStack {
        Label(
          variant.isStory ? "1080 × 1920" : "1080 × 1080",
          systemImage: variant.isStory ? "rectangle.portrait" : "square"
        )
        Spacer()
        ProgressView()
      }
    }
  }

  @MainActor
  private func renderPosters() {
    do {
      for variant in SubdivisionPosterVariant.allCases {
        renderedImages[variant] = try SubdivisionPosterRenderer.render(
          definition: definition,
          geometry: geometry,
          visitedCodes: visitedCodes,
          visitedColor: visitedColor,
          variant: variant
        )
      }
    } catch {
      renderError = error.localizedDescription
    }
  }
}

private enum SubdivisionPosterVariant: String, CaseIterable {
  case countrySquare
  case countryStory
  case mapSquare
  case mapStory

  var isStory: Bool {
    self == .countryStory || self == .mapStory
  }

  var isMapOnly: Bool {
    self == .mapSquare || self == .mapStory
  }

  var size: CGSize {
    isStory ? CGSize(width: 540, height: 960) : CGSize(width: 540, height: 540)
  }
}

@MainActor
private enum SubdivisionPosterRenderer {
  static func render(
    definition: CountrySubdivisionDefinition,
    geometry: [MapPrefecture],
    visitedCodes: Set<String>,
    visitedColor: Color,
    variant: SubdivisionPosterVariant
  ) throws -> UIImage {
    let content = SubdivisionPosterView(
      definition: definition,
      geometry: geometry,
      visitedCodes: visitedCodes,
      visitedColor: visitedColor,
      variant: variant
    )
    .frame(width: variant.size.width, height: variant.size.height)
    let renderer = ImageRenderer(content: content)
    renderer.proposedSize = ProposedViewSize(variant.size)
    renderer.scale = 2
    guard let image = renderer.uiImage else {
      throw CocoaError(.fileWriteUnknown)
    }
    return image
  }
}

private struct SubdivisionPosterView: View {
  let definition: CountrySubdivisionDefinition
  let geometry: [MapPrefecture]
  let visitedCodes: Set<String>
  let visitedColor: Color
  let variant: SubdivisionPosterVariant

  private var titleText: String {
    "MY \(englishCountryName.uppercased())"
  }

  private var countText: String {
    "\(visitedCodes.count) / \(definition.totalCount) \(definition.nativeUnitName.uppercased())"
  }

  private var percentageText: String {
    (Double(visitedCodes.count) / Double(definition.totalCount) * 100)
      .formatted(.number.precision(.fractionLength(1))) + "%"
  }

  var body: some View {
    VStack(spacing: variant.isStory ? 44 : 20) {
      if !variant.isMapOnly {
        header
      }

      posterMap
        .frame(height: mapHeight)

      if !variant.isMapOnly {
        stats
      } else {
        Text("Colorvia")
          .font(.system(size: 15, weight: .semibold, design: .serif))
          .foregroundStyle(posterSecondary)
      }
    }
    .padding(.horizontal, 38)
    .padding(.vertical, variant.isStory ? 76 : 30)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(red: 0.95, green: 0.97, blue: 0.95))
    .foregroundStyle(Color(red: 0.10, green: 0.19, blue: 0.20))
  }

  private var header: some View {
    VStack(spacing: 5) {
      Text(titleText)
        .font(.system(size: variant.isStory ? 34 : 27, weight: .bold, design: .rounded))
      Text("COLORVIA")
        .font(.system(size: 10, weight: .semibold, design: .rounded))
        .tracking(3)
        .foregroundStyle(posterSecondary)
    }
  }

  private var stats: some View {
    VStack(spacing: 7) {
      Text(countText)
        .font(.system(size: 21, weight: .semibold, design: .rounded))
        .minimumScaleFactor(0.7)
      Text(percentageText)
        .font(.system(size: 15, weight: .medium, design: .rounded))
        .foregroundStyle(posterSecondary)
    }
  }

  private var posterMap: some View {
    Canvas { context, size in
      let side = min(size.width, size.height)
      let rect = CGRect(
        x: (size.width - side) / 2,
        y: (size.height - side) / 2,
        width: side,
        height: side
      )
      for subdivision in geometry {
        let path = Path { path in
          for polygon in subdivision.polygons where polygon.count > 2 {
            let first = polygon[0]
            path.move(
              to: CGPoint(
                x: rect.minX + first.x * rect.width,
                y: rect.minY + first.y * rect.height
              )
            )
            for point in polygon.dropFirst() {
              path.addLine(
                to: CGPoint(
                  x: rect.minX + point.x * rect.width,
                  y: rect.minY + point.y * rect.height
                )
              )
            }
            path.closeSubpath()
          }
        }
        context.fill(
          path,
          with: .color(
            visitedCodes.contains(subdivision.code)
              ? visitedColor : Color(red: 0.83, green: 0.87, blue: 0.83)
          )
        )
        context.stroke(path, with: .color(.white.opacity(0.9)), lineWidth: 0.7)
      }
    }
    .background(Color(red: 0.83, green: 0.92, blue: 0.92))
    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
  }

  private var mapHeight: CGFloat {
    if variant.isMapOnly { return variant.isStory ? 720 : 410 }
    return variant.isStory ? 540 : 330
  }

  private var englishCountryName: String {
    Locale(identifier: "en").localizedString(forRegionCode: definition.countryCode)
      ?? definition.countryCode
  }

  private var posterSecondary: Color {
    Color(red: 0.22, green: 0.42, blue: 0.43)
  }
}
