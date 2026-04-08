# DropType — Complete Development Specification
## FCP Workflow Extension · Mac App Store · v1.0

---

## 1. PROJECT OVERVIEW

**Product**: DropType — AI caption extension for Final Cut Pro  
**Platform**: macOS 13+ (Ventura), Apple Silicon + Intel  
**Distribution**: Mac App Store  
**Bundle ID**: `app.droptype.macos`  
**Extension Bundle ID**: `app.droptype.macos.extension`  
**Pricing**: Free / $29 Pro / $79 Studio (one-time, in-app purchase)

### What the App Does
1. User opens DropType inside Final Cut Pro (Workflow Extension panel)
2. User selects a clip or timeline range
3. DropType extracts audio and runs WhisperKit on-device transcription
4. User reviews/edits word-level transcript in a text editor
5. User selects caption style, font, colors, and language
6. DropType generates FCPXML with styled Title clips, word-by-word timed
7. FCPXML is injected directly into the FCP timeline
8. Captions appear in the FCP timeline ready for final export

---

## 2. TECH STACK

| Layer | Technology |
|---|---|
| Language | Swift 6.0 |
| UI Framework | SwiftUI |
| Extension SDK | Apple FCP Workflow Extensions SDK |
| Transcription | WhisperKit (Argmax, MIT license) |
| Translation | Apple Translation framework (macOS 15+) + LibreTranslate fallback |
| FCPXML | Custom Swift generator (Pipeline Neo optional) |
| Audio | AVFoundation (extraction + WAV conversion) |
| In-App Purchase | StoreKit 2 |
| Storage | UserDefaults + FileManager (brand presets as JSON) |
| Distribution | Mac App Store (sandboxed) |
| CI/CD | GitHub Actions → Xcode Cloud |

---

## 3. XCODE PROJECT STRUCTURE

```
DropType/
├── DropType.xcodeproj
├── DropType/                        # Main app target (host)
│   ├── App/
│   │   ├── DropTypeApp.swift
│   │   └── ContentView.swift
│   ├── Purchase/
│   │   ├── StoreManager.swift
│   │   └── PurchaseView.swift
│   └── Resources/
│       ├── Assets.xcassets
│       └── Info.plist
├── DropTypeExtension/               # FCP Workflow Extension target
│   ├── ExtensionProvider.swift      # Entry point — conforms to NSObject + FCP protocol
│   ├── Views/
│   │   ├── MainExtensionView.swift  # Root SwiftUI view
│   │   ├── TranscriptEditorView.swift
│   │   ├── StylePickerView.swift
│   │   ├── FontPickerView.swift
│   │   ├── BrandPresetView.swift
│   │   ├── TranslatorView.swift
│   │   └── PreviewView.swift
│   ├── Models/
│   │   ├── TranscriptWord.swift
│   │   ├── BrandPreset.swift
│   │   ├── CaptionStyle.swift
│   │   └── DropTypeSettings.swift
│   ├── Services/
│   │   ├── AudioExtractor.swift
│   │   ├── WhisperService.swift
│   │   ├── TranslationService.swift
│   │   ├── FCPXMLGenerator.swift
│   │   └── FontManager.swift
│   └── Resources/
│       └── Info.plist
└── Shared/
    ├── BrandPreset.swift            # Shared model
    └── Constants.swift
```

---

## 4. XCODE SETUP

### Step 1 — Create the Xcode project
```
1. Xcode → New Project → macOS → App
   - Product Name: DropType
   - Bundle ID: app.droptype.macos
   - Language: Swift
   - Interface: SwiftUI
   - Minimum Deployment: macOS 13.0

2. Add a new target:
   File → New → Target → macOS → Final Cut Pro Workflow Extension
   - Product Name: DropTypeExtension
   - Bundle ID: app.droptype.macos.extension
```

### Step 2 — Swift Package Dependencies
Add these in Xcode → Package Dependencies:
```swift
// Package.swift or via Xcode UI

// 1. WhisperKit (on-device transcription)
.package(url: "https://github.com/argmaxinc/WhisperKit.git", from: "0.9.0")

// 2. Pipeline Neo (optional — FCPXML parsing helpers)
.package(url: "https://github.com/latenitefilms/pipeline-neo", from: "0.1.0")
```

### Step 3 — Entitlements (app.droptype.macos.entitlements)
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <!-- Required for sandbox -->
  <key>com.apple.security.app-sandbox</key>
  <true/>
  <!-- Read user-selected files (for audio import) -->
  <key>com.apple.security.files.user-selected.read-only</key>
  <true/>
  <!-- Write user-selected files (for FCPXML export) -->
  <key>com.apple.security.files.user-selected.read-write</key>
  <true/>
  <!-- For WhisperKit model downloads -->
  <key>com.apple.security.network.client</key>
  <true/>
  <!-- For Translation API -->
  <key>com.apple.security.network.client</key>
  <true/>
</dict>
</plist>
```

### Step 4 — Extension Info.plist additions
```xml
<key>NSExtension</key>
<dict>
  <key>NSExtensionAttributes</key>
  <dict>
    <key>ProApplications</key>
    <array>
      <string>com.apple.FinalCut</string>
    </array>
  </dict>
  <key>NSExtensionPointIdentifier</key>
  <string>com.apple.professional-video-applications.workflow-extension</string>
  <key>NSExtensionPrincipalClass</key>
  <string>$(PRODUCT_MODULE_NAME).ExtensionProvider</string>
</dict>
```

---

## 5. CORE DATA MODELS

### TranscriptWord.swift
```swift
import Foundation

struct TranscriptWord: Identifiable, Codable {
  let id: UUID
  var text: String
  var startTime: Double    // seconds
  var endTime: Double      // seconds
  var confidence: Float
  var isEdited: Bool
  
  init(text: String, startTime: Double, endTime: Double, confidence: Float = 1.0) {
    self.id = UUID()
    self.text = text
    self.startTime = startTime
    self.endTime = endTime
    self.confidence = confidence
    self.isEdited = false
  }
}

struct TranscriptSegment: Identifiable, Codable {
  let id: UUID
  var words: [TranscriptWord]
  var translatedWords: [TranscriptWord]?
  var language: String // "en", "es", "fr" etc.
}
```

### BrandPreset.swift
```swift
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
  var wordsPerFrame: Int              // 1–5
  var yPositionPercent: Double        // 0.0 top → 1.0 bottom (0.80 = lower third)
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
  
  enum CaptionStyleType: String, Codable, CaseIterable {
    case highlight, block, outline
  }
  
  enum WordAnimation: String, Codable, CaseIterable {
    case pop, fade, slide, none
  }
}

extension BrandPreset {
  static let defaultPreset = BrandPreset(
    name: "Default",
    activeWordHex: "#FFFFFF",
    inactiveWordHex: "rgba(255,255,255,0.5)",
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
```

### CaptionStyle.swift
```swift
enum CaptionStyleType: String, CaseIterable {
  case highlight  // Active word changes color; no background
  case block      // Each word has solid pill background; active = accent color
  case outline    // Words have stroke; active word inverts
}
```

---

## 6. AUDIO EXTRACTION (AudioExtractor.swift)

WhisperKit needs WAV audio. FCP exports will be various formats. This service handles conversion.

```swift
import AVFoundation
import Foundation

class AudioExtractor {
  
  /// Extract audio from any video/audio file and convert to 16kHz WAV
  /// WhisperKit requires: 16kHz, mono, 32-bit float PCM
  func extractWAV(from url: URL) async throws -> URL {
    let asset = AVAsset(url: url)
    
    // Check audio tracks exist
    let audioTracks = try await asset.loadTracks(withMediaType: .audio)
    guard !audioTracks.isEmpty else {
      throw AudioError.noAudioTrack
    }
    
    // Output path
    let outputURL = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString)
      .appendingPathExtension("wav")
    
    // Create export session
    guard let exportSession = AVAssetExportSession(
      asset: asset,
      presetName: AVAssetExportPresetPassthrough
    ) else { throw AudioError.exportFailed }
    
    // Use audio settings for WhisperKit compatibility
    let audioSettings: [String: Any] = [
      AVFormatIDKey: kAudioFormatLinearPCM,
      AVSampleRateKey: 16000,           // WhisperKit requires 16kHz
      AVNumberOfChannelsKey: 1,          // Mono
      AVLinearPCMBitDepthKey: 32,
      AVLinearPCMIsFloatKey: true,
      AVLinearPCMIsNonInterleaved: false
    ]
    
    // Export using AVAssetWriter for precise control
    let writer = try AVAssetWriter(url: outputURL, fileType: .wav)
    let writerInput = AVAssetWriterInput(
      mediaType: .audio,
      outputSettings: audioSettings
    )
    writer.add(writerInput)
    
    let readerOutput = AVAssetReaderAudioMixOutput(
      audioTracks: audioTracks,
      audioSettings: audioSettings
    )
    let reader = try AVAssetReader(asset: asset)
    reader.add(readerOutput)
    
    reader.startReading()
    writer.startWriting()
    writer.startSession(atSourceTime: .zero)
    
    await withCheckedContinuation { continuation in
      writerInput.requestMediaDataWhenReady(on: .global()) {
        while writerInput.isReadyForMoreMediaData {
          if let buffer = readerOutput.copyNextSampleBuffer() {
            writerInput.append(buffer)
          } else {
            writerInput.markAsFinished()
            writer.finishWriting { continuation.resume() }
            return
          }
        }
      }
    }
    
    guard writer.status == .completed else {
      throw AudioError.exportFailed
    }
    
    return outputURL
  }
  
  enum AudioError: LocalizedError {
    case noAudioTrack
    case exportFailed
    var errorDescription: String? {
      switch self {
      case .noAudioTrack: return "No audio track found in the selected clip."
      case .exportFailed: return "Failed to extract audio. Please try again."
      }
    }
  }
}
```

---

## 7. TRANSCRIPTION SERVICE (WhisperService.swift)

```swift
import Foundation
import WhisperKit

@MainActor
class WhisperService: ObservableObject {
  
  @Published var isLoading = false
  @Published var loadingProgress: Double = 0
  @Published var transcriptionProgress: Double = 0
  @Published var error: String?
  
  private var whisperKit: WhisperKit?
  
  // Model selection: tiny (fast), base, small, medium, large-v3 (accurate)
  // Default: large-v3-turbo for balance of speed + accuracy
  var selectedModel = "large-v3-turbo"
  
  func loadModel() async {
    isLoading = true
    loadingProgress = 0
    
    do {
      let config = WhisperKitConfig(
        model: selectedModel,
        modelRepo: "argmaxinc/whisperkit-coreml"
      )
      
      whisperKit = try await WhisperKit(config) { progress in
        Task { @MainActor in
          self.loadingProgress = progress.fractionCompleted
        }
      }
    } catch {
      self.error = error.localizedDescription
    }
    
    isLoading = false
  }
  
  func transcribe(audioURL: URL, language: String = "en") async throws -> [TranscriptWord] {
    guard let kit = whisperKit else {
      await loadModel()
      guard let kit = whisperKit else {
        throw TranscriptionError.modelNotLoaded
      }
      _ = kit  // suppress warning
    }
    
    transcriptionProgress = 0
    
    // Run transcription with word-level timestamps
    let options = DecodingOptions(
      language: language == "auto" ? nil : language,
      wordTimestamps: true,           // CRITICAL: word-level timing
      verbose: false
    )
    
    guard let results = try await whisperKit?.transcribe(
      audioPath: audioURL.path,
      decodeOptions: options
    ) else { throw TranscriptionError.failed }
    
    // Flatten all segments → words
    var words: [TranscriptWord] = []
    for segment in results {
      guard let wordTimings = segment.wordTimings else { continue }
      for timing in wordTimings {
        let word = TranscriptWord(
          text: timing.word.trimmingCharacters(in: .whitespaces),
          startTime: Double(timing.start),
          endTime: Double(timing.end),
          confidence: timing.probability
        )
        if !word.text.isEmpty {
          words.append(word)
        }
      }
    }
    
    return words
  }
  
  enum TranscriptionError: LocalizedError {
    case modelNotLoaded
    case failed
    var errorDescription: String? {
      switch self {
      case .modelNotLoaded: return "Whisper model failed to load."
      case .failed: return "Transcription failed. Please check the audio file."
      }
    }
  }
}
```

---

## 8. TRANSLATION SERVICE (TranslationService.swift)

```swift
import Foundation
import Translation  // macOS 15+ only
import NaturalLanguage

class TranslationService {
  
  // macOS 15+ uses Apple's on-device Translation framework
  // macOS 13–14 falls back to a basic LibreTranslate endpoint (user-configurable)
  
  let supportedLanguages: [(code: String, name: String)] = [
    ("es", "Spanish"), ("fr", "French"), ("pt", "Portuguese"),
    ("de", "German"), ("it", "Italian"), ("ja", "Japanese"),
    ("ko", "Korean"), ("zh", "Chinese (Simplified)"),
    ("ar", "Arabic"), ("hi", "Hindi"), ("ru", "Russian"),
    ("nl", "Dutch"), ("pl", "Polish"), ("tr", "Turkish"),
    ("vi", "Vietnamese"), ("th", "Thai"), ("uk", "Ukrainian"),
  ]
  
  /// Translate an array of words to target language
  /// Returns new [TranscriptWord] with translated text, preserving original timestamps
  func translate(words: [TranscriptWord], from source: String, to target: String) async throws -> [TranscriptWord] {
    
    // Join words into sentences for better translation context
    let fullText = words.map { $0.text }.joined(separator: " ")
    
    let translatedText: String
    
    if #available(macOS 15, *) {
      translatedText = try await translateWithApple(text: fullText, source: source, target: target)
    } else {
      translatedText = try await translateWithLibre(text: fullText, source: source, target: target)
    }
    
    // Re-align translated words to original timestamps
    // Strategy: split by whitespace and redistribute timestamps proportionally
    return alignTranslatedWords(
      originalWords: words,
      translatedText: translatedText,
      language: target
    )
  }
  
  @available(macOS 15, *)
  private func translateWithApple(text: String, source: String, target: String) async throws -> String {
    let sourceLocale = Locale.Language(languageCode: .init(rawValue: source))
    let targetLocale = Locale.Language(languageCode: .init(rawValue: target))
    
    let session = TranslationSession(
      sourceLocale: sourceLocale,
      targetLocale: targetLocale
    )
    
    let request = TranslationRequest(sourceText: text)
    let response = try await session.translate(request)
    return response.targetText
  }
  
  private func translateWithLibre(text: String, source: String, target: String) async throws -> String {
    // LibreTranslate self-hosted or free endpoint
    // NOTE: Requires network entitlement and user must agree to terms
    guard let url = URL(string: "https://libretranslate.com/translate") else {
      throw TranslationError.unavailable
    }
    
    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    
    let body: [String: Any] = [
      "q": text,
      "source": source,
      "target": target,
      "format": "text"
    ]
    
    request.httpBody = try JSONSerialization.data(withJSONObject: body)
    
    let (data, _) = try await URLSession.shared.data(for: request)
    let response = try JSONDecoder().decode(LibreResponse.self, from: data)
    return response.translatedText
  }
  
  /// Align translated words back to original timestamps
  private func alignTranslatedWords(
    originalWords: [TranscriptWord],
    translatedText: String,
    language: String
  ) -> [TranscriptWord] {
    let translatedTokens = translatedText.components(separatedBy: " ").filter { !$0.isEmpty }
    let totalDuration = (originalWords.last?.endTime ?? 0) - (originalWords.first?.startTime ?? 0)
    let startTime = originalWords.first?.startTime ?? 0
    
    guard !translatedTokens.isEmpty else { return originalWords }
    
    let tokenDuration = totalDuration / Double(translatedTokens.count)
    
    return translatedTokens.enumerated().map { i, token in
      TranscriptWord(
        text: token,
        startTime: startTime + Double(i) * tokenDuration,
        endTime: startTime + Double(i + 1) * tokenDuration
      )
    }
  }
  
  struct LibreResponse: Codable {
    let translatedText: String
  }
  
  enum TranslationError: LocalizedError {
    case unavailable
    var errorDescription: String? { "Translation unavailable on this macOS version." }
  }
}
```

---

## 9. FONT MANAGER (FontManager.swift)

Custom font loading — users can use ANY font installed on their Mac.

```swift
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
    let weight: Int           // 100–900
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
    
    // Sort: user-added fonts first, then alphabetical by family
    self.availableFonts = fonts.sorted { a, b in
      if a.familyName != b.familyName { return a.familyName < b.familyName }
      return a.weight > b.weight // heavier weights first within family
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
```

---

## 10. FCPXML GENERATOR (FCPXMLGenerator.swift)

This is the most critical service. It generates the FCPXML file that FCP imports.

```swift
import Foundation

class FCPXMLGenerator {
  
  struct GenerationConfig {
    let words: [TranscriptWord]
    let preset: BrandPreset
    let timelineFrameRate: Double    // e.g. 30, 29.97, 24, 60
    let wordsPerGroup: Int           // from preset.wordsPerFrame
    let projectName: String
    let eventName: String
  }
  
  func generate(config: GenerationConfig) throws -> String {
    let groups = groupWords(config.words, perGroup: config.wordsPerGroup)
    let fps = config.timelineFrameRate
    
    var titleClips = ""
    for group in groups {
      titleClips += generateTitleClip(group: group, config: config, fps: fps)
    }
    
    return """
    <?xml version="1.0" encoding="UTF-8"?>
    <!DOCTYPE fcpxml>
    <fcpxml version="1.10">
      <resources>
        <format id="r1" name="FFVideoFormat\(frameRateName(fps))p"
          frameDuration="\(frameDuration(fps))"
          width="1080" height="1920" colorSpace="1-1-1 (Rec. 709)"/>
        \(generateFontResource(config.preset))
      </resources>
      <library>
        <event name="\(xmlEscape(config.eventName))">
          <project name="\(xmlEscape(config.projectName))_DropType_Captions">
            <sequence format="r1" duration="\(totalDuration(config.words, fps: fps))" tcStart="0s">
              <spine>
                \(titleClips)
              </spine>
            </sequence>
          </project>
        </event>
      </library>
    </fcpxml>
    """
  }
  
  private func groupWords(_ words: [TranscriptWord], perGroup: Int) -> [[TranscriptWord]] {
    var groups: [[TranscriptWord]] = []
    var current: [TranscriptWord] = []
    for (i, word) in words.enumerated() {
      current.append(word)
      if current.count == perGroup || i == words.count - 1 {
        groups.append(current)
        current = []
      }
    }
    return groups
  }
  
  private func generateTitleClip(group: [TranscriptWord], config: GenerationConfig, fps: Double) -> String {
    guard let first = group.first, let last = group.last else { return "" }
    
    let startFrame = timeToFrame(first.startTime, fps: fps)
    let endFrame = timeToFrame(last.endTime, fps: fps)
    let duration = endFrame - startFrame
    
    let preset = config.preset
    let fontName = preset.fontName
    let fontSize = Int(preset.fontSize)
    let activeColor = preset.activeWordHex
    let inactiveColor = preset.inactiveWordHex
    
    // Build RTF-style text with color coding per word
    // FCP uses <text-style> elements for per-word styling
    let textElements = group.enumerated().map { i, word in
      // Each word becomes a text-style span
      // In the actual animation, we'll use keyframes to swap colors
      return generateWordElement(
        word: word,
        index: i,
        groupStart: first.startTime,
        groupEnd: last.endTime,
        fontName: fontName,
        fontSize: fontSize,
        activeColor: activeColor,
        inactiveColor: inactiveColor,
        fps: fps
      )
    }.joined(separator: "\n")
    
    return """
    <title name="DropType_\(xmlEscape(group.map{$0.text}.joined(separator:"_")))"
      lane="1"
      offset="\(fcpTime(first.startTime, fps: fps))"
      duration="\(fcpTime(last.endTime - first.startTime, fps: fps))"
      start="\(fcpTime(first.startTime, fps: fps))">
      <param name="Position" key="9999/999166631/999166632/1/100/101" value="0 \(yPosition(preset.yPositionPercent))"/>
      <param name="Flatten" key="9999/999166631/999166632/1/323/999169573/999169574" value="1"/>
      <text>
        \(textElements)
      </text>
      <text-style-def id="ts_\(first.id.uuidString.prefix(8))">
        <text-style
          font="\(xmlEscape(fontName))"
          fontSize="\(fontSize)"
          fontColor="\(inactiveColor)"
          bold="\(preset.fontWeight == "Bold" || preset.fontWeight == "Black" ? "1" : "0")"
          alignment="center"
          strokeColor="\(preset.strokeHex)"
          strokeWidth="\(preset.strokeWidth)"/>
      </text-style-def>
    </title>
    """
  }
  
  private func generateWordElement(
    word: TranscriptWord,
    index: Int,
    groupStart: Double,
    groupEnd: Double,
    fontName: String,
    fontSize: Int,
    activeColor: String,
    inactiveColor: String,
    fps: Double
  ) -> String {
    // Word timing for highlight keyframe
    let activateAt = word.startTime - groupStart
    let deactivateAt = word.endTime - groupStart
    
    return """
    <text-style ref="ts_word_\(index)">\(xmlEscape(word.text.uppercased())) </text-style>
    """
    // NOTE: Full keyframe animation for color switching requires Motion template approach
    // See Section 11 for Motion template integration (recommended for production)
  }
  
  // MARK: — Time helpers
  
  private func fcpTime(_ seconds: Double, fps: Double) -> String {
    // FCP uses rational time: frames/timebase
    let timebase = Int(fps * 100)  // e.g. 30fps → 3000
    let frames = Int(seconds * fps * 100)
    return "\(frames)/\(timebase)s"
  }
  
  private func timeToFrame(_ seconds: Double, fps: Double) -> Int {
    Int(seconds * fps)
  }
  
  private func frameDuration(_ fps: Double) -> String {
    // e.g. 30fps → "100/3000s", 29.97 → "1001/30000s"
    switch fps {
    case 24: return "100/2400s"
    case 25: return "100/2500s"
    case 29.97: return "1001/30000s"
    case 30: return "100/3000s"
    case 60: return "100/6000s"
    default: return "100/3000s"
    }
  }
  
  private func frameRateName(_ fps: Double) -> String {
    switch fps {
    case 24: return "HD1080p24"
    case 25: return "HD1080p25"
    case 29.97: return "HD1080p2997"
    case 30: return "HD1080p30"
    case 60: return "HD1080p60"
    default: return "HD1080p30"
    }
  }
  
  private func totalDuration(_ words: [TranscriptWord], fps: Double) -> String {
    let total = words.last?.endTime ?? 0
    return fcpTime(total, fps: fps)
  }
  
  private func yPosition(_ pct: Double) -> Double {
    // FCP y-coordinate: 0 = center, positive = up, negative = down
    // pct 0.8 = 80% down = negative y value
    let halfHeight = 960.0  // 1920/2
    return halfHeight - (pct * 1920.0)
  }
  
  private func generateFontResource(_ preset: BrandPreset) -> String {
    // Register the font with FCP if it's a non-system font
    return "<!-- Font: \(xmlEscape(preset.fontName)) -->"
  }
  
  private func xmlEscape(_ str: String) -> String {
    str.replacingOccurrences(of: "&", with: "&amp;")
       .replacingOccurrences(of: "<", with: "&lt;")
       .replacingOccurrences(of: ">", with: "&gt;")
       .replacingOccurrences(of: "\"", with: "&quot;")
  }
}
```

---

## 11. MOTION TEMPLATE INTEGRATION

For production-quality word-by-word highlight animations, FCPXML Title clips should reference Motion templates. This is how all professional tools (Captionator, mCaptionsAI) do it.

### Step 1 — Create Motion templates
```
1. Open Motion 5
2. File → New → Final Cut Title
3. Set up three templates:
   - DropType_Highlight.motn
   - DropType_Block.motn
   - DropType_Outline.motn

4. In each template, add:
   - Text layer with "Publish" checkbox enabled
   - Color parameter for Active Word Color (published)
   - Color parameter for Inactive Word Color (published)
   - Font parameter (published — allows FCPXML to set font)
   - Position Y parameter (published)
   
5. File → Publish Template
   - Category: DropType
   - Template saves to ~/Movies/Motion Templates/Titles/DropType/
```

### Step 2 — Reference Motion template in FCPXML
```xml
<!-- Instead of raw title element, reference the Motion template -->
<title ref="r_DropType_Highlight" 
  name="DropType Caption"
  offset="2967971/90000s"
  duration="45/90000s">
  <param name="Active Color" key="published_active_color" value="1 0.122 0.557 1"/>
  <param name="Inactive Color" key="published_inactive_color" value="1 1 1 1"/>
  <param name="Font Name" key="published_font" value="Montserrat-Black"/>
  <param name="Word" key="published_word" value="DROP"/>
</title>
```

### Step 3 — Package templates with the app
```
1. Add .motn files to the Xcode project (Bundle Resources)
2. On first launch, copy templates to:
   ~/Movies/Motion Templates/Titles/DropType/
3. FCP picks them up automatically on next launch
```

---

## 12. MAIN EXTENSION UI

### MainExtensionView.swift
```swift
import SwiftUI

struct MainExtensionView: View {
  @StateObject private var whisperService = WhisperService()
  @StateObject private var fontManager = FontManager()
  @StateObject private var translationService = TranslationService()
  @StateObject private var presetManager = PresetManager()
  
  @State private var words: [TranscriptWord] = []
  @State private var translatedWords: [TranscriptWord] = []
  @State private var currentStep: Step = .idle
  @State private var selectedLanguage = "en"
  @State private var isTranslating = false
  
  enum Step { case idle, transcribing, editing, dropping, done }
  
  var body: some View {
    VStack(spacing: 0) {
      // Header
      HStack {
        Text("DROP").font(.custom("Montserrat-Black", size: 18)).foregroundColor(.pink) +
        Text("TYPE").font(.custom("Montserrat-Black", size: 18)).foregroundColor(.white)
        Spacer()
        stepIndicator
      }
      .padding(16)
      .background(Color.black)
      
      Divider().background(Color.white.opacity(0.1))
      
      ScrollView {
        VStack(spacing: 20) {
          switch currentStep {
          case .idle:
            IdleView(onTranscribe: startTranscription)
          case .transcribing:
            TranscribingView(progress: whisperService.transcriptionProgress)
          case .editing:
            TranscriptEditorView(
              words: $words,
              translatedWords: $translatedWords,
              translationService: translationService,
              selectedLanguage: $selectedLanguage,
              onDrop: proceedToDrop
            )
            StylePickerView(presetManager: presetManager, fontManager: fontManager)
          case .dropping:
            DroppingView()
          case .done:
            DoneView(onReset: { currentStep = .idle; words = [] })
          }
        }
        .padding(16)
      }
    }
    .background(Color(hex: "0F0F0F"))
    .preferredColorScheme(.dark)
  }
  
  var stepIndicator: some View {
    HStack(spacing: 4) {
      ForEach(["Audio", "Edit", "Drop"], id: \.self) { label in
        Text(label).font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(.white.opacity(0.3))
      }
    }
  }
  
  func startTranscription() {
    currentStep = .transcribing
    Task {
      do {
        let extractor = AudioExtractor()
        // TODO: Get audio URL from FCP selection via extension API
        let audioURL = URL(fileURLWithPath: "/path/to/selected/clip.mov")
        let wavURL = try await extractor.extractWAV(from: audioURL)
        words = try await whisperService.transcribe(audioURL: wavURL, language: selectedLanguage)
        currentStep = .editing
      } catch {
        // Show error
        currentStep = .idle
      }
    }
  }
  
  func proceedToDrop() {
    currentStep = .dropping
    Task {
      let generator = FCPXMLGenerator()
      let wordsToUse = translatedWords.isEmpty ? words : translatedWords
      let config = FCPXMLGenerator.GenerationConfig(
        words: wordsToUse,
        preset: presetManager.activePreset,
        timelineFrameRate: 29.97,  // Get from FCP context
        wordsPerGroup: presetManager.activePreset.wordsPerFrame,
        projectName: "DropType_Export",
        eventName: "DropType"
      )
      
      do {
        let xml = try generator.generate(config: config)
        try dropIntoFCP(xml: xml)
        currentStep = .done
      } catch {
        currentStep = .editing
      }
    }
  }
  
  func dropIntoFCP(xml: String) throws {
    // Write FCPXML to temp file
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("DropType_\(UUID().uuidString).fcpxml")
    try xml.write(to: url, atomically: true, encoding: .utf8)
    
    // Use FCP extension API to import
    // NOTE: FCP Workflow Extension API provides a method to import FCPXML
    // This is accessed via the extension's ProExtensionDataSource protocol
    // extensionDataSource.importFCPXML(url: url)
  }
}
```

---

## 13. FONT PICKER UI (FontPickerView.swift)

Inspired by CapCut's font selector — searchable, scrollable, with live preview.

```swift
import SwiftUI

struct FontPickerView: View {
  @ObservedObject var fontManager: FontManager
  @State private var searchQuery = ""
  @State private var isExpanded = false
  
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      // Header
      Button(action: { withAnimation { isExpanded.toggle() } }) {
        HStack {
          Text("FONT").font(.system(size: 10, weight: .medium)).foregroundColor(.white.opacity(0.4))
          Spacer()
          Text(fontManager.selectedFont?.familyName ?? "Select Font")
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.white)
          Image(systemName: "chevron.down")
            .foregroundColor(.white.opacity(0.4))
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(8)
      }
      .buttonStyle(.plain)
      
      if isExpanded {
        VStack(spacing: 8) {
          // Search
          HStack {
            Image(systemName: "magnifyingglass").foregroundColor(.white.opacity(0.4))
            TextField("Search fonts...", text: $searchQuery)
              .textFieldStyle(.plain)
              .foregroundColor(.white)
          }
          .padding(10)
          .background(Color.white.opacity(0.06))
          .cornerRadius(8)
          
          // Font list
          ScrollView {
            LazyVStack(spacing: 0) {
              ForEach(fontManager.filteredFonts(query: searchQuery)) { font in
                FontRow(font: font, isSelected: fontManager.selectedFont?.id == font.id) {
                  fontManager.selectedFont = font
                }
              }
            }
          }
          .frame(height: 280)
          .background(Color.white.opacity(0.04))
          .cornerRadius(8)
        }
      }
    }
  }
}

struct FontRow: View {
  let font: FontManager.FontInfo
  let isSelected: Bool
  let onTap: () -> Void
  
  var body: some View {
    Button(action: onTap) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          // Live font preview
          Text("DROP TYPE")
            .font(.custom(font.postScriptName, size: 16))
            .foregroundColor(isSelected ? Color(hex: "ED318E") : .white)
          Text(font.displayName)
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.white.opacity(0.4))
        }
        Spacer()
        if isSelected {
          Image(systemName: "checkmark")
            .foregroundColor(Color(hex: "ED318E"))
            .font(.system(size: 12, weight: .bold))
        }
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)
      .background(isSelected ? Color(hex: "ED318E").opacity(0.1) : Color.clear)
    }
    .buttonStyle(.plain)
    Divider().background(Color.white.opacity(0.06))
  }
}
```

---

## 14. BRAND PRESET MANAGER (PresetManager.swift)

```swift
import Foundation
import Combine

class PresetManager: ObservableObject {
  @Published var presets: [BrandPreset] = []
  @Published var activePresetID: UUID?
  
  var activePreset: BrandPreset {
    presets.first { $0.id == activePresetID } ?? BrandPreset.defaultPreset
  }
  
  private let presetKey = "droptype.presets"
  private let activeKey = "droptype.activePreset"
  
  init() {
    load()
    if presets.isEmpty {
      presets = [BrandPreset.defaultPreset]
      activePresetID = BrandPreset.defaultPreset.id
      save()
    }
  }
  
  func save() {
    if let data = try? JSONEncoder().encode(presets) {
      UserDefaults.standard.set(data, forKey: presetKey)
    }
    UserDefaults.standard.set(activePresetID?.uuidString, forKey: activeKey)
  }
  
  func load() {
    if let data = UserDefaults.standard.data(forKey: presetKey),
       let decoded = try? JSONDecoder().decode([BrandPreset].self, from: data) {
      presets = decoded
    }
    if let idStr = UserDefaults.standard.string(forKey: activeKey) {
      activePresetID = UUID(uuidString: idStr)
    }
  }
  
  func addPreset(_ preset: BrandPreset) {
    presets.append(preset)
    activePresetID = preset.id
    save()
  }
  
  func deletePreset(_ id: UUID) {
    presets.removeAll { $0.id == id }
    if activePresetID == id { activePresetID = presets.first?.id }
    save()
  }
  
  func updateActive(_ updated: BrandPreset) {
    if let idx = presets.firstIndex(where: { $0.id == updated.id }) {
      presets[idx] = updated
      save()
    }
  }
  
  // Pro check: free tier limited to 1 preset
  var canAddPreset: Bool {
    // Check StoreKit purchase status
    return StoreManager.shared.isPro || presets.count < 1
  }
}
```

---

## 15. IN-APP PURCHASES (StoreManager.swift)

```swift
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
```

---

## 16. GITHUB + VERCEL SETUP

### Repository Structure
```
droptype/
├── app/                     # Xcode project (Swift)
│   ├── DropType.xcodeproj
│   └── ...
├── website/                 # Vercel website
│   ├── index.html
│   ├── privacy.html
│   ├── terms.html
│   └── vercel.json
├── .github/
│   └── workflows/
│       ├── build.yml        # Build + test on PR
│       └── release.yml      # Archive + upload to TestFlight
└── README.md
```

### vercel.json
```json
{
  "version": 2,
  "builds": [{ "src": "website/**", "use": "@vercel/static" }],
  "routes": [
    { "src": "/", "dest": "/website/index.html" },
    { "src": "/privacy", "dest": "/website/privacy.html" },
    { "src": "/terms", "dest": "/website/terms.html" }
  ],
  "headers": [
    {
      "source": "/(.*)",
      "headers": [
        { "key": "X-Content-Type-Options", "value": "nosniff" },
        { "key": "X-Frame-Options", "value": "DENY" }
      ]
    }
  ]
}
```

### .github/workflows/build.yml
```yaml
name: Build DropType

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]

jobs:
  build:
    runs-on: macos-15
    steps:
      - uses: actions/checkout@v4
      - name: Select Xcode
        run: sudo xcode-select -switch /Applications/Xcode_16.2.app
      - name: Build
        run: |
          xcodebuild clean build \
            -project app/DropType.xcodeproj \
            -scheme DropType \
            -configuration Debug \
            CODE_SIGNING_ALLOWED=NO
      - name: Test
        run: |
          xcodebuild test \
            -project app/DropType.xcodeproj \
            -scheme DropTypeTests \
            -destination 'platform=macOS'
```

---

## 17. APP STORE SUBMISSION CHECKLIST

### App Store Connect Setup
- [ ] Create app record: `app.droptype.macos`
- [ ] App Name: `DropType — Captions for FCP`
- [ ] Category: **Photo & Video** (primary), **Productivity** (secondary)
- [ ] Age Rating: 4+ (no objectionable content)
- [ ] Price: Free (with in-app purchases)
- [ ] In-App Purchases: Pro ($29.99), Studio ($79.99)

### Required Metadata
```
App Name (30 chars max):
DropType — Captions for FCP

Subtitle (30 chars max):
Branded AI captions in 60 sec

Keywords (100 chars):
final cut pro,captions,FCP plugin,animated captions,subtitles,AI,brand,video editing

Description:
[Use App Store description from brand copy doc]

What's New (v1.0):
First release. Drop branded, word-synced animated captions into Final Cut Pro — your font, your colors, on-device AI. No subscription.
```

### Screenshots Required
```
macOS screenshots (1280×800 or 1440×900):
1. Extension open inside FCP — shows panel + timeline
2. Font picker open with live preview
3. Brand preset builder
4. Before/After split — FCP default vs DropType
5. Translator open — English → Spanish caption track
```

### Privacy Manifest (PrivacyInfo.xcprivacy)
```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC ...>
<plist version="1.0">
<dict>
  <key>NSPrivacyCollectedDataTypes</key>
  <array>
    <!-- No data collected — all on-device -->
  </array>
  <key>NSPrivacyAccessedAPITypes</key>
  <array>
    <dict>
      <key>NSPrivacyAccessedAPIType</key>
      <string>NSPrivacyAccessedAPICategoryFileTimestamp</string>
      <key>NSPrivacyAccessedAPITypeReasons</key>
      <array><string>C617.1</string></array>
    </dict>
  </dict>
  <key>NSPrivacyTrackingDomains</key>
  <array/>
  <key>NSPrivacyTracking</key>
  <false/>
</dict>
</plist>
```

---

## 18. DEVELOPMENT PHASES

### Phase 1 — Core Loop (Weeks 1–4)
- [ ] Xcode project + extension target setup
- [ ] FCP Extension SDK integration — panel appears in FCP
- [ ] WhisperKit integration — audio in → words + timestamps out
- [ ] Minimal FCPXML generator — basic Title clips, hardcoded style
- [ ] Manual audio file import (file picker) → captions → FCPXML → FCP
- **Goal**: Ugly but working. Audio in → FCP titles out.

### Phase 2 — Brand System (Weeks 5–10)
- [ ] Font Manager — all system fonts, searchable, live preview
- [ ] Brand Preset system — save/load/apply
- [ ] Three caption styles (Highlight, Block, Outline)
- [ ] Color pickers for active/inactive words, background
- [ ] Y-position control (lower third %)
- [ ] Words-per-frame slider
- [ ] Motion template creation (Highlight, Block, Outline)
- [ ] SwiftUI polish — dark theme, DropType brand colors
- **Goal**: Fully branded, usable daily tool.

### Phase 3 — Translation (Weeks 8–12, parallel)
- [ ] Apple Translation framework integration (macOS 15+)
- [ ] Language selector (40+ languages)
- [ ] Side-by-side transcript editor (original + translated)
- [ ] Toggle: export original / translated / both tracks
- [ ] LibreTranslate fallback for macOS 13–14
- **Goal**: Full bilingual caption export.

### Phase 4 — Polish + App Store (Weeks 11–18)
- [ ] StoreKit 2 in-app purchases
- [ ] Free tier enforcement (3 exports, watermark)
- [ ] App icon (1024×1024, pink DT monogram)
- [ ] App Store screenshots (5 required)
- [ ] Privacy manifest
- [ ] Sandbox testing
- [ ] TestFlight beta — target 20 FCP creators
- [ ] App Store submission
- **Goal**: Live on Mac App Store.

### Phase 5 — Growth Features (Post-launch)
- [ ] Batch processing (queue multiple clips)
- [ ] SRT export alongside FCPXML
- [ ] iCloud sync for brand presets
- [ ] Whisper model selection UI (speed vs accuracy)
- [ ] Auto-detect FCP timeline framerate via extension API
- [ ] Emoji overlay support

---

## 19. USEFUL REFERENCES

| Resource | URL |
|---|---|
| FCP Workflow Extension Docs | https://developer.apple.com/documentation/professional-video-applications/workflow-extensions |
| Build a Workflow Extension | https://developer.apple.com/documentation/professional_video_applications/workflow_extensions/building_a_workflow_extension |
| FCPXML Reference | https://developer.apple.com/documentation/professional_video_applications/fcpxml_reference |
| WhisperKit GitHub | https://github.com/argmaxinc/WhisperKit |
| Apple Translation Framework | https://developer.apple.com/documentation/translation |
| StoreKit 2 | https://developer.apple.com/documentation/storekit |
| FCP Cafe (community) | https://fcp.cafe |
| Pipeline Neo (FCPXML) | https://github.com/latenitefilms/pipeline-neo |

---

*DropType Dev Spec v1.0 — April 2026*  
*droptype.app · hello@droptype.app*
