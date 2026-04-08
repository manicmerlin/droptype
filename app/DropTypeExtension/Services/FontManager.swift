import SwiftUI
import CoreText
import AppKit

class FontManager: ObservableObject {

  @Published var availableFonts: [FontInfo] = []
  @Published var selectedFont: FontInfo?

  struct FontInfo: Identifiable, Codable, Hashable {
    let id: String            // PostScript name (unique)
    let familyName: String
    let displayName: String
    let postScriptName: String
    let isItalic: Bool
    let isBold: Bool
    let weight: Int           // 100-900
  }

  init() {
    loadSystemFonts()
  }

  func loadSystemFonts() {
    // Get all fonts installed on the system
    let collection = CTFontCollectionCreateFromAvailableFonts(nil)
    guard let descriptors = CTFontCollectionCreateMatchingFontDescriptors(collection) as? [CTFontDescriptor] else { return }

    var fonts: [FontInfo] = []
    var seenPostScript: Set<String> = []

    for descriptor in descriptors {
      guard let postScriptName = CTFontDescriptorCopyAttribute(descriptor, kCTFontNameAttribute) as? String,
            !seenPostScript.contains(postScriptName) else { continue }

      let familyName = CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute) as? String ?? postScriptName
      let displayName = CTFontDescriptorCopyAttribute(descriptor, kCTFontDisplayNameAttribute) as? String ?? familyName

      // Get weight trait
      let traits = CTFontDescriptorCopyAttribute(descriptor, kCTFontTraitsAttribute) as? [String: Any]
      let weightValue = traits?[kCTFontWeightTrait as String] as? CGFloat ?? 0
      let symbolicTraits = traits?[kCTFontSymbolicTrait as String] as? UInt32 ?? 0

      let isBold = (symbolicTraits & CTFontSymbolicTraits.boldTrait.rawValue) != 0
      let isItalic = (symbolicTraits & CTFontSymbolicTraits.italicTrait.rawValue) != 0
      let weight = Int((weightValue + 1) * 450) // normalize to 100-900

      seenPostScript.insert(postScriptName)
      fonts.append(FontInfo(
        id: postScriptName,
        familyName: familyName,
        displayName: displayName,
        postScriptName: postScriptName,
        isItalic: isItalic,
        isBold: isBold,
        weight: max(100, min(900, weight))
      ))
    }

    // Sort: alphabetical by family, heavier weights first within family
    self.availableFonts = fonts.sorted { a, b in
      if a.familyName != b.familyName { return a.familyName < b.familyName }
      return a.weight > b.weight
    }

    // Default: first Black/Heavy/ExtraBold available, fallback Montserrat
    selectedFont = fonts.first { $0.postScriptName.contains("Black") || $0.weight >= 800 }
      ?? fonts.first { $0.familyName == "Montserrat" }
      ?? fonts.first
  }

  /// Get SwiftUI Font from FontInfo at a given size
  func swiftUIFont(from info: FontInfo, size: CGFloat) -> Font {
    Font.custom(info.postScriptName, size: size)
  }

  /// Get NSFont for rendering in UI previews
  func nsFont(from info: FontInfo, size: CGFloat) -> NSFont {
    NSFont(name: info.postScriptName, size: size) ?? NSFont.boldSystemFont(ofSize: size)
  }

  /// Filter fonts by search query
  func filteredFonts(query: String) -> [FontInfo] {
    if query.isEmpty { return availableFonts }
    return availableFonts.filter {
      $0.familyName.localizedCaseInsensitiveContains(query) ||
      $0.displayName.localizedCaseInsensitiveContains(query)
    }
  }
}
