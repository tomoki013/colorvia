import Foundation
import Observation
import StoreKit

enum StoreProduct {
  static let removeAdsID = "io.tmkch.colorvia.removeads"
}

enum PurchaseVerificationError: Error {
  case unverified
}

@MainActor
@Observable
final class PurchaseManager {
  static let shared = PurchaseManager(entitlementStore: .shared)

  private(set) var removeAdsProduct: Product?
  private(set) var isLoadingProducts = false
  private(set) var purchaseInFlight = false
  private(set) var lastErrorMessage: String?
  /// True after a product request came back empty or failed, so the purchase
  /// card can offer a retry instead of a button that stays disabled forever.
  private(set) var productLoadFailed = false

  private let entitlementStore: AdEntitlementStore
  private var updatesTask: Task<Void, Never>?
  private var didStart = false

  init(entitlementStore: AdEntitlementStore) {
    self.entitlementStore = entitlementStore
  }

  /// Starts listening for transactions from other devices, refunds and family
  /// sharing, applies any existing entitlement, then loads the product.
  /// The entitlement comes first because it is answered from the device: owners
  /// must not see ads while the App Store request is slow or offline.
  func start() async {
    guard !didStart else { return }
    didStart = true
    updatesTask = Task { [weak self] in
      await self?.observeTransactionUpdates()
    }
    await refreshEntitlements()
    await loadProducts()
  }

  /// Safe to call repeatedly: does nothing once the product is in hand or
  /// while a request is already running. A launch made offline used to leave
  /// the purchase button disabled until the app was killed.
  func loadProducts() async {
    guard removeAdsProduct == nil, !isLoadingProducts else { return }
    isLoadingProducts = true
    defer { isLoadingProducts = false }
    do {
      let products = try await Product.products(for: [StoreProduct.removeAdsID])
      removeAdsProduct = products.first
      productLoadFailed = products.isEmpty
    } catch {
      productLoadFailed = true
    }
  }

  func clearError() {
    lastErrorMessage = nil
  }

  func purchaseRemoveAds() async {
    guard let product = removeAdsProduct, !purchaseInFlight else { return }
    purchaseInFlight = true
    defer { purchaseInFlight = false }
    do {
      let result = try await product.purchase()
      switch result {
      case .success(let verification):
        let transaction = try checkVerified(verification)
        apply(transaction)
        await transaction.finish()
      case .userCancelled, .pending:
        break
      @unknown default:
        break
      }
    } catch StoreKitError.userCancelled {
      // Not an error from the person's point of view.
    } catch {
      lastErrorMessage = error.localizedDescription
    }
  }

  /// Returns whether Remove Ads is owned afterwards, so the caller can say
  /// "restored" or "nothing to restore" instead of appearing to do nothing.
  /// Returns nil when the sync itself failed (error already recorded) or was
  /// cancelled at the sign-in prompt.
  @discardableResult
  func restorePurchases() async -> Bool? {
    do {
      try await AppStore.sync()
    } catch StoreKitError.userCancelled {
      return nil
    } catch {
      lastErrorMessage = error.localizedDescription
      return nil
    }
    return await refreshEntitlements()
  }

  private func observeTransactionUpdates() async {
    for await update in Transaction.updates {
      guard let transaction = try? checkVerified(update) else { continue }
      apply(transaction)
      await transaction.finish()
    }
  }

  @discardableResult
  private func refreshEntitlements() async -> Bool {
    var owned = false
    for await result in Transaction.currentEntitlements {
      guard let transaction = try? checkVerified(result),
        transaction.productID == StoreProduct.removeAdsID
      else { continue }
      owned = owned || transaction.revocationDate == nil
    }
    entitlementStore.applyPurchaseState(owned)
    return owned
  }

  private func apply(_ transaction: Transaction) {
    guard transaction.productID == StoreProduct.removeAdsID else { return }
    entitlementStore.applyPurchaseState(transaction.revocationDate == nil)
  }

  private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
    switch result {
    case .unverified: throw PurchaseVerificationError.unverified
    case .verified(let value): return value
    }
  }
}
