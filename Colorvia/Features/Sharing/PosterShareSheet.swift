import SwiftUI
import UIKit

/// The four posters every map can be shared as.
enum PosterVariant: CaseIterable, Hashable {
  case square
  case story
  case mapSquare
  case mapStory

  var isStory: Bool { self == .story || self == .mapStory }
  var isMapOnly: Bool { self == .mapSquare || self == .mapStory }

  /// In points; posters are rendered at 2×, so 1080 pixels wide.
  var size: CGSize {
    isStory ? CGSize(width: 540, height: 960) : CGSize(width: 540, height: 540)
  }

  var pixelDimensions: String {
    isStory ? "1080 × 1920" : "1080 × 1080"
  }

  var iconName: String {
    isStory ? "rectangle.portrait" : "square"
  }
}

enum PosterPalette {
  static let paper = Color(red: 0.95, green: 0.97, blue: 0.95)
  static let ink = Color(red: 0.10, green: 0.19, blue: 0.20)
  static let secondaryInk = Color(red: 0.22, green: 0.42, blue: 0.43)
  static let sea = Color(red: 0.83, green: 0.92, blue: 0.92)
  static let land = Color(red: 0.83, green: 0.87, blue: 0.83)
}

/// Renders a map's posters and offers each one to the system share sheet.
/// What is on the poster is up to the caller.
struct PosterShareSheet<Poster: View>: View {
  let title: String
  let fullPosterTitle: String
  let message: String
  @ViewBuilder let poster: (PosterVariant) -> Poster

  @Environment(\.dismiss) private var dismiss
  @State private var renderedImages: [PosterVariant: UIImage] = [:]
  @State private var sharePayload: ColorviaSharePayload?
  @State private var renderError: String?

  var body: some View {
    NavigationStack {
      List {
        Section(fullPosterTitle) {
          shareRow(.square)
          shareRow(.story)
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
      .navigationTitle(title)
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
    .task { await renderPosters() }
    .sheet(item: $sharePayload) { payload in
      ColorviaActivityShareSheet(payload: payload)
        .presentationDetents([.large])
    }
    .alert(
      title,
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
  private func shareRow(_ variant: PosterVariant) -> some View {
    if let image = renderedImages[variant] {
      Button {
        sharePayload = ColorviaSharePayload(image: image, message: message)
      } label: {
        Label {
          VStack(alignment: .leading, spacing: 3) {
            Text(variant.pixelDimensions)
            Text(
              variant.isStory
                ? L10n.text("subdivision_share.story") : L10n.text("subdivision_share.square")
            )
            .font(.caption)
            .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: variant.iconName)
        }
      }
    } else {
      HStack {
        Label(variant.pixelDimensions, systemImage: variant.iconName)
        Spacer()
        ProgressView()
      }
    }
  }

  /// `ImageRenderer` has to run on the main actor, so the sheet gets a turn
  /// between posters to appear and show each one as it becomes ready.
  private func renderPosters() async {
    for variant in PosterVariant.allCases where renderedImages[variant] == nil {
      await Task.yield()
      guard !Task.isCancelled else { return }
      let renderer = ImageRenderer(
        content: poster(variant).frame(width: variant.size.width, height: variant.size.height)
      )
      renderer.proposedSize = ProposedViewSize(variant.size)
      renderer.scale = 2
      guard let image = renderer.uiImage else {
        renderError = CocoaError(.fileWriteUnknown).localizedDescription
        return
      }
      renderedImages[variant] = image
    }
  }
}
