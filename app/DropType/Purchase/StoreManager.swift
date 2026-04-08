import StoreKit
import Foundation

@MainActor
class StoreManager: ObservableObject {
  static let shared = StoreManager()

  @Published var products: [Product] = []
  @Published var isPro = false
  @Published var isStudio = false

  // Product IDs — must match App Store Connect
  let productIDs = [
    "app.droptype.pro",     // $29 one-time
    "app.droptype.studio",  // $79 one-time
  ]

  init() {
    Task { await loadProducts(); await checkEntitlements() }
  }

  func loadProducts() async {
    products = (try? await Product.products(for: Set(productIDs))) ?? []
  }

  func purchase(_ product: Product) async throws {
    let result = try await product.purchase()
    switch result {
    case .success(let verification):
      let transaction = try verification.payloadValue
      await transaction.finish()
      await checkEntitlements()
    case .userCancelled: break
    case .pending: break
    @unknown default: break
    }
  }

  func checkEntitlements() async {
    for await result in Transaction.currentEntitlements {
      if let transaction = try? result.payloadValue {
        switch transaction.productID {
        case "app.droptype.pro": isPro = true
        case "app.droptype.studio": isPro = true; isStudio = true
        default: break
        }
      }
    }
  }

  func restore() async {
    try? await AppStore.sync()
    await checkEntitlements()
  }
}
