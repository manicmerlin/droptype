import Foundation

enum CaptionStyleType: String, CaseIterable, Codable {
  case highlight  // Active word changes color; no background
  case block      // Each word has solid pill background; active = accent color
  case outline    // Words have stroke; active word inverts
}
