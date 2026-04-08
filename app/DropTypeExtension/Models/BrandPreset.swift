import SwiftUI

struct BrandPreset: Identifiable, Codable {
  var id: UUID = UUID()
  var name: String                    // "Hialeah Park", "Default", etc.

  // Colors stored as hex strings for Codable compatibility
  var activeWordHex: String           // "#ED318E"
  var inactiveWordHex: String         // "#FFFFFF"
  var backgroundHex: String?          // nil = transparent
  var backgroundOpacity: Double       // 0.0 = transparent

  // Font
  var fontName: String                // PostScript name e.g. "Montserrat-Black"
  var fontSize: Double                // Points, scaled for output
  var fontWeight: String              // "Black", "Bold", "Regular"
  var textTransform: TextTransform    // .uppercase, .lowercase, .none

  // Layout
  var captionStyle: CaptionStyleType  // .highlight, .block, .outline
  var wordsPerFrame: Int              // 1-5
  var yPositionPercent: Double        // 0.0 top -> 1.0 bottom (0.80 = lower third)
  var textAlignment: TextAlignment    // .center, .leading, .trailing

  // Animation
  var wordAnimation: WordAnimation    // .pop, .fade, .slide, .none
  var animationDuration: Double       // seconds for build in/out

  // Outline (for .outline style)
  var strokeHex: String               // outline color
  var strokeWidth: Double             // pts

  enum TextTransform: String, Codable, CaseIterable {
    case uppercase, lowercase, none
  }

  enum TextAlignment: String, Codable, CaseIterable {
    case center, leading, trailing
  }

  enum WordAnimation: String, Codable, CaseIterable {
    case pop, fade, slide, none
  }
}

extension BrandPreset {
  static let defaultPreset = BrandPreset(
    name: "Default",
    activeWordHex: "#FFFFFF",
    inactiveWordHex: "#808080",
    backgroundHex: nil,
    backgroundOpacity: 0,
    fontName: "Montserrat-Black",
    fontSize: 72,
    fontWeight: "Black",
    textTransform: .uppercase,
    captionStyle: .highlight,
    wordsPerFrame: 3,
    yPositionPercent: 0.80,
    textAlignment: .center,
    wordAnimation: .pop,
    animationDuration: 0.08,
    strokeHex: "#000000",
    strokeWidth: 0
  )
}
