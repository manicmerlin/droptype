import SwiftUI
import StoreKit

struct PurchaseView: View {
  @EnvironmentObject var storeManager: StoreManager
  @State private var isPurchasing = false
  @State private var errorMessage: String?

  var body: some View {
    VStack(spacing: 24) {
      // Header
      Text("UPGRADE")
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .foregroundColor(Color(hex: "ED318E"))
        .tracking(3)

      Text("Unlock\nDropType")
        .font(.custom("Montserrat-Black", size: 32))
        .foregroundColor(.white)
        .multilineTextAlignment(.center)

      // Product cards
      ForEach(storeManager.products.sorted(by: { $0.price < $1.price })) { product in
        productCard(product)
      }

      if storeManager.products.isEmpty {
        Text("Loading products...")
          .font(.system(size: 13))
          .foregroundColor(.white.opacity(0.3))
      }

      // Restore
      Button(action: {
        Task { await storeManager.restore() }
      }) {
        Text("Restore Purchases")
          .font(.system(size: 12, weight: .medium))
          .foregroundColor(.white.opacity(0.4))
      }
      .buttonStyle(.plain)

      if let error = errorMessage {
        Text(error)
          .font(.system(size: 11))
          .foregroundColor(.red)
      }
    }
    .padding(24)
    .background(Color(hex: "0F0F0F"))
  }

  func productCard(_ product: Product) -> some View {
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        VStack(alignment: .leading, spacing: 4) {
          Text(product.displayName)
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
          Text(product.description)
            .font(.system(size: 12))
            .foregroundColor(.white.opacity(0.4))
            .lineLimit(2)
        }
        Spacer()
        Text(product.displayPrice)
          .font(.system(size: 24, weight: .black))
          .foregroundColor(Color(hex: "ED318E"))
      }

      Button(action: {
        isPurchasing = true
        Task {
          do {
            try await storeManager.purchase(product)
          } catch {
            errorMessage = error.localizedDescription
          }
          isPurchasing = false
        }
      }) {
        Text(isPurchasing ? "Processing..." : "Purchase")
          .font(.system(size: 14, weight: .bold))
          .foregroundColor(.white)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 12)
          .background(Color(hex: "ED318E"))
          .cornerRadius(8)
      }
      .buttonStyle(.plain)
      .disabled(isPurchasing)
    }
    .padding(16)
    .background(Color.white.opacity(0.04))
    .cornerRadius(12)
    .overlay(
      RoundedRectangle(cornerRadius: 12)
        .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
    )
  }
}
