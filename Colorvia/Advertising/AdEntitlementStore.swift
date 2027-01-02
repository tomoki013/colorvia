import Foundation
import Observation

/// Whether the person owns Remove Ads. Written by `PurchaseManager`, read by
/// everything that shows ads or a supporter feature.
@MainActor
@Observable
final class AdEntitlementStore {
  static let shared = AdEntitlementStore()

  private(set) var isAdFree = false
  /// False until StoreKit has answered once. Until then `isAdFree` is only the
  /// default, and ads must wait rather than assume nothing was bought.
  private(set) var isResolved = false

  /// Ads, and the consent and tracking prompts that precede them, are only for
  /// people known not to own Remove Ads.
  var allowsAds: Bool { isResolved && !isAdFree }

  /// Whether to keep room for a banner. Unlike `allowsAds` this needs an answer
  /// from the first frame, so until StoreKit replies it goes by the last launch.
  /// It only affects layout and never grants or shows anything.
  var reservesAdSpace: Bool { isResolved ? !isAdFree : !wasAdFree }

  private let defaults: UserDefaults
  private let wasAdFree: Bool

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    wasAdFree = defaults.bool(forKey: PreferenceKeys.lastKnownAdFree)
  }

  /// Called by `PurchaseManager` when the remove-ads entitlement changes.
  func applyPurchaseState(_ owned: Bool) {
    isAdFree = owned
    isResolved = true
    defaults.set(owned, forKey: PreferenceKeys.lastKnownAdFree)
  }
}
