import Foundation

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
