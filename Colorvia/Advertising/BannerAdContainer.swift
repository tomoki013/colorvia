import SwiftUI

extension View {
  /// Places the banner under the map and its statistics sheet, never over the
  /// map or the floating controls.
  func bottomBannerAd() -> some View {
    modifier(BottomBannerAd())
  }
}

private struct BottomBannerAd: ViewModifier {
  /// iPhone SE-class heights leave too little map after sheet + 50pt banner.
  private static let minimumContainerHeight: CGFloat = 700

  @State private var containerHeight: CGFloat = 0

  func body(content: Content) -> some View {
    content
      .safeAreaInset(edge: .bottom, spacing: 0) {
        BannerAdContainer(isEnabled: containerHeight >= Self.minimumContainerHeight)
      }
      // Measured outside the inset and including the safe areas: the full
      // height of the window, which showing the banner cannot change. It does
      // change when a folding iPhone opens or closes.
      .onGeometryChange(for: CGFloat.self) { proxy in
        proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
      } action: {
        containerHeight = $0
      }
  }
}

/// Collapses completely unless the configured ad service has a renderable banner.
struct BannerAdContainer: View {
  /// When false, no ad request is made.
  let isEnabled: Bool

  @Environment(AdServiceController.self) private var adController
  @Environment(AdEntitlementStore.self) private var entitlementStore
  @State private var didLoadAd = false

  private var canRequest: Bool {
    isEnabled
      && adController.canShowAds
      && entitlementStore.allowsAds
  }

  var body: some View {
    Group {
      if canRequest {
        BannerAdView { loaded in
          withAnimation(.easeOut(duration: 0.2)) {
            didLoadAd = loaded
          }
        }
        .frame(width: 320, height: 50)
        .opacity(didLoadAd ? 1 : 0)
        .frame(maxWidth: .infinity)
        .frame(height: didLoadAd ? 58 : 0)
        .clipped()
        .background(ColorviaTheme.background.opacity(didLoadAd ? 1 : 0))
      }
    }
    .frame(maxWidth: .infinity)
    .accessibilityHidden(!didLoadAd)
  }
}
