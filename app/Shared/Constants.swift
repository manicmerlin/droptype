import Foundation
import SwiftUI

enum DropTypeConstants {
  static let bundleID = "app.droptype.macos"
  static let extensionBundleID = "app.droptype.macos.extension"

  static let pinkHex = "#ED318E"
  static let defaultFontName = "Montserrat-Black"
  static let defaultFontSize: Double = 72

  // Free tier limits
  static let freeExportsPerMonth = 3
  static let freeMaxPresets = 1

  // Pro tier
  static let proMaxPresets = 5
  static let proProductID = "app.droptype.pro"
  static let studioProductID = "app.droptype.studio"

  // WhisperKit
  static let defaultWhisperModel = "large-v3-turbo"
  static let whisperModelRepo = "argmaxinc/whisperkit-coreml"

  // FCPXML
  static let fcpxmlVersion = "1.10"
  static let defaultFrameRate: Double = 29.97
}

// MARK: - Color hex extension (shared between targets)

extension Color {
  init(hex: String) {
    let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
    var int: UInt64 = 0
    Scanner(string: hex).scanHexInt64(&int)
    let a, r, g, b: UInt64
    switch hex.count {
    case 6:
      (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
    case 8:
      (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
    default:
      (a, r, g, b) = (255, 0, 0, 0)
    }
    self.init(
      .sRGB,
      red: Double(r) / 255,
      green: Double(g) / 255,
      blue: Double(b) / 255,
      opacity: Double(a) / 255
    )
  }
}
