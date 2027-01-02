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

/// Holds the banner's space from the first frame, whether or not an ad arrives.
/// If the space only opened once an ad loaded, the controls above would move and
/// the ad would land under a finger already on its way to a button.
struct BannerAdContainer: View {
  private static let height: CGFloat = 58

  /// When false, no space is kept and no ad request is made.
  let isEnabled: Bool

  @Environment(AdServiceController.self) private var adController
  @Environment(AdEntitlementStore.self) private var entitlementStore
  @State private var didLoadAd = false

  private var reservesSpace: Bool {
    isEnabled && adController.adsEnabled && entitlementStore.reservesAdSpace
  }

  private var canRequest: Bool {
    isEnabled
      && adController.canShowAds
      && entitlementStore.allowsAds
  }

  var body: some View {
    ZStack {
      if canRequest {
        BannerAdView { loaded in
          withAnimation(.easeOut(duration: 0.2)) {
            didLoadAd = loaded
          }
        }
        .frame(width: 320, height: 50)
        .opacity(didLoadAd ? 1 : 0)
        .allowsHitTesting(didLoadAd)
      }
    }
    .frame(maxWidth: .infinity)
    .frame(height: reservesSpace ? Self.height : 0)
    .background(ColorviaTheme.background)
    .accessibilityHidden(!didLoadAd)
  }
}
