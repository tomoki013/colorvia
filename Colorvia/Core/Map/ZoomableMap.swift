import SwiftUI

/// The frame around every on-screen map: pinch and double-tap zoom from 1× to
/// 4×, bounded panning while zoomed, and explicit zoom controls.
struct ZoomableMap<Content: View>: View {
  /// Compact maps are previews, drawn without the zoom controls.
  let compact: Bool
  let accessibilityLabel: String
  let accessibilityValue: String
  @ViewBuilder let content: Content

  @State private var scale: CGFloat = 1
  @State private var lastScale: CGFloat = 1
  @State private var offset: CGSize = .zero
  @State private var lastOffset: CGSize = .zero

  var body: some View {
    GeometryReader { proxy in
      ZStack(alignment: .topLeading) {
        ColorviaTheme.sea

        content
          .scaleEffect(scale)
          .offset(offset)

        if !compact {
          controls(in: proxy.size)
            .padding(12)
        }
      }
      .contentShape(Rectangle())
      .clipShape(RoundedRectangle(cornerRadius: compact ? 18 : 28, style: .continuous))
      .gesture(gesture(in: proxy.size))
      .onTapGesture(count: 2) {
        if scale > 1 {
          reset()
        } else {
          setScale(2, in: proxy.size)
        }
      }
      .accessibilityLabel(accessibilityLabel)
      .accessibilityValue(accessibilityValue)
    }
  }

  private func controls(in size: CGSize) -> some View {
    HStack(spacing: 0) {
      controlButton(icon: "minus", label: L10n.text("map.zoom_out"), disabled: scale <= 1) {
        setScale(scale - 0.5, in: size)
      }
      Divider().frame(height: 20)
      controlButton(icon: "plus", label: L10n.text("map.zoom_in"), disabled: scale >= 4) {
        setScale(scale + 0.5, in: size)
      }
      Divider().frame(height: 20)
      controlButton(
        icon: "arrow.counterclockwise",
        label: L10n.text("map.reset"),
        disabled: scale == 1 && offset == .zero
      ) {
        reset()
      }
    }
    .padding(.horizontal, 3)
    .background(.ultraThinMaterial, in: Capsule())
    .overlay(Capsule().stroke(.white.opacity(0.65), lineWidth: 0.5))
    .shadow(color: ColorviaTheme.ink.opacity(0.1), radius: 8, y: 3)
  }

  private func controlButton(
    icon: String,
    label: String,
    disabled: Bool,
    action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      Image(systemName: icon)
        .font(.system(size: 13, weight: .semibold))
        .frame(width: 37, height: 36)
        .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .foregroundStyle(disabled ? ColorviaTheme.secondaryInk.opacity(0.35) : ColorviaTheme.ink)
    .disabled(disabled)
    .accessibilityLabel(label)
  }

  private func gesture(in size: CGSize) -> some Gesture {
    MagnifyGesture()
      .onChanged { value in
        scale = min(max(lastScale * value.magnification, 1), 4)
        offset = clamped(offset, in: size, at: scale)
      }
      .onEnded { _ in
        lastScale = scale
        offset = clamped(offset, in: size, at: scale)
        lastOffset = offset
      }
      .simultaneously(
        with:
          DragGesture(minimumDistance: 3)
          .onChanged { value in
            guard scale > 1 else { return }
            offset = clamped(
              CGSize(
                width: lastOffset.width + value.translation.width,
                height: lastOffset.height + value.translation.height
              ),
              in: size,
              at: scale
            )
          }
          .onEnded { _ in
            offset = clamped(offset, in: size, at: scale)
            lastOffset = offset
          }
      )
  }

  private func setScale(_ proposedScale: CGFloat, in size: CGSize) {
    withAnimation(.easeOut(duration: 0.22)) {
      scale = min(max(proposedScale, 1), 4)
      lastScale = scale
      offset = clamped(offset, in: size, at: scale)
      lastOffset = offset
    }
  }

  private func reset() {
    withAnimation(.easeOut(duration: 0.28)) {
      scale = 1
      lastScale = 1
      offset = .zero
      lastOffset = .zero
    }
  }

  private func clamped(_ proposedOffset: CGSize, in size: CGSize, at scale: CGFloat) -> CGSize {
    guard scale > 1 else { return .zero }
    let maximumX = size.width * (scale - 1) / 2
    let maximumY = size.height * (scale - 1) / 2
    return CGSize(
      width: min(max(proposedOffset.width, -maximumX), maximumX),
      height: min(max(proposedOffset.height, -maximumY), maximumY)
    )
  }
}
