import SwiftUI

@main
struct DropTypeApp: App {
  @StateObject private var storeManager = StoreManager.shared

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environmentObject(storeManager)
    }
  }
}
