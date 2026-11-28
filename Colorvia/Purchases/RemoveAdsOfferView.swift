import SwiftUI

/// The one place Remove Ads is offered. Settings shows it in full; the share
/// sheet shows the compact form under the posters, where someone who has just
/// made something they like is most likely to want the supporter colours.
///
/// Renders nothing when ads are switched off in the build, and the compact form
/// renders nothing once the purchase is owned, so callers never need to check.
struct RemoveAdsOfferView: View {
  enum Style {
    case full
    case compact
  }

  var style: Style = .full

  @Environment(AdEntitlementStore.self) private var entitlementStore
  @Environment(PurchaseManager.self) private var purchaseManager
  @State private var restoreMessage: String?

  var body: some View {
    if AppConfiguration.current.adsEnabled, style == .full || !entitlementStore.isAdFree {
      card
        .task { await purchaseManager.loadProducts() }
        .alert(
          L10n.text("purchase.error_title"),
          isPresented: Binding(
            get: { restoreMessage != nil || purchaseManager.lastErrorMessage != nil },
            set: {
              if !$0 {
                restoreMessage = nil
                purchaseManager.clearError()
              }
            }
          )
        ) {
          Button("OK", role: .cancel) {}
        } message: {
          Text(restoreMessage ?? purchaseManager.lastErrorMessage ?? "")
        }
    }
  }

  private var card: some View {
    VStack(alignment: .leading, spacing: 12) {
      Label(
        title,
        systemImage: entitlementStore.isAdFree ? "checkmark.seal.fill" : "rectangle.slash"
      )
      .font(.headline)
      .foregroundStyle(ColorviaTheme.ink)

      Text(
        entitlementStore.isAdFree
          ? L10n.text("settings.remove_ads_thanks_message")
          : L10n.text("settings.remove_ads_footer")
      )
      .font(.subheadline)
      .foregroundStyle(ColorviaTheme.secondaryInk)
      .fixedSize(horizontal: false, vertical: true)

      if !entitlementStore.isAdFree {
        perks
        purchaseButton
        if purchaseManager.productLoadFailed, purchaseManager.removeAdsProduct == nil {
          Text(L10n.text("purchase.unavailable"))
            .font(.caption)
            .foregroundStyle(ColorviaTheme.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
        }
      }

      if style == .full {
        Button {
          Task {
            switch await purchaseManager.restorePurchases() {
            case true?: restoreMessage = L10n.text("purchase.restore_success")
            case false?: restoreMessage = L10n.text("purchase.restore_none")
            case nil: break
            }
          }
        } label: {
          Text(L10n.text("settings.restore_purchases"))
        }
        .font(.caption)
        .foregroundStyle(ColorviaTheme.secondaryInk)
        .disabled(purchaseManager.purchaseInFlight)
      }
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(ColorviaTheme.card, in: RoundedRectangle(cornerRadius: 20))
  }

  private var title: String {
    if entitlementStore.isAdFree { return L10n.text("settings.remove_ads_thanks_title") }
    return style == .compact ? L10n.text("premium.share_title") : L10n.text("settings.remove_ads")
  }

  private var perks: some View {
    HStack(alignment: .top, spacing: 10) {
      HStack(spacing: -4) {
        ForEach(MapColorPreference.allCases.filter(\.isPremium), id: \.self) { color in
          Circle()
            .fill(color.color)
            .frame(width: 14, height: 14)
            .overlay(Circle().stroke(ColorviaTheme.card, lineWidth: 1.5))
        }
      }
      .padding(.top, 2)
      .accessibilityHidden(true)
      Text(L10n.text("premium.perks"))
        .font(.footnote)
        .foregroundStyle(ColorviaTheme.ink)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  @ViewBuilder
  private var purchaseButton: some View {
    if purchaseManager.removeAdsProduct == nil, purchaseManager.productLoadFailed {
      Button {
        Task { await purchaseManager.loadProducts() }
      } label: {
        buttonLabel(text: L10n.text("purchase.retry"), price: nil)
      }
      .buttonStyle(.plain)
      .disabled(purchaseManager.isLoadingProducts)
    } else {
      Button {
        Task { await purchaseManager.purchaseRemoveAds() }
      } label: {
        buttonLabel(
          text: L10n.text("settings.remove_ads"),
          price: purchaseManager.removeAdsProduct?.displayPrice
        )
      }
      .buttonStyle(.plain)
      .disabled(purchaseManager.removeAdsProduct == nil || purchaseManager.purchaseInFlight)
      .accessibilityIdentifier("remove-ads-purchase")
    }
  }

  private func buttonLabel(text: String, price: String?) -> some View {
    HStack {
      if purchaseManager.purchaseInFlight || purchaseManager.isLoadingProducts {
        ProgressView()
          .tint(ColorviaTheme.background)
      }
      Text(text)
      Spacer()
      if let price {
        Text(price)
      }
    }
    .font(.subheadline.weight(.semibold))
    .foregroundStyle(ColorviaTheme.background)
    .padding(.horizontal, 16)
    .frame(height: 48)
    .background(ColorviaTheme.accentDeep, in: RoundedRectangle(cornerRadius: 12))
  }
}
