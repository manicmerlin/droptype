import SwiftUI

struct MainExtensionView: View {
  @StateObject private var whisperService = WhisperService()
  @StateObject private var fontManager = FontManager()
  @StateObject private var presetManager = PresetManager()

  @State private var words: [TranscriptWord] = []
  @State private var translatedWords: [TranscriptWord] = []
  @State private var currentStep: Step = .idle
  @State private var selectedLanguage = "en"
  @State private var errorMessage: String?

  private let translationService = TranslationService()

  enum Step { case idle, transcribing, editing, dropping, done }

  var body: some View {
    VStack(spacing: 0) {
      // Header
      HStack {
        Text("DROP").font(.custom("Montserrat-Black", size: 18)).foregroundColor(Color(hex: "ED318E")) +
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
            idleView
          case .transcribing:
            transcribingView
          case .editing:
            TranscriptEditorView(
              words: $words,
              translatedWords: $translatedWords,
              selectedLanguage: $selectedLanguage
            )
            StylePickerView(presetManager: presetManager, fontManager: fontManager)
            dropButton
          case .dropping:
            droppingView
          case .done:
            doneView
          }

          if let error = errorMessage {
            Text(error)
              .font(.system(size: 12, design: .monospaced))
              .foregroundColor(.red)
              .padding(12)
              .frame(maxWidth: .infinity)
              .background(Color.red.opacity(0.1))
              .cornerRadius(8)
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
        Text(label)
          .font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(stepColor(for: label))
      }
    }
  }

  private func stepColor(for label: String) -> Color {
    switch (label, currentStep) {
    case ("Audio", .transcribing): return Color(hex: "ED318E")
    case ("Edit", .editing): return Color(hex: "ED318E")
    case ("Drop", .dropping), ("Drop", .done): return Color(hex: "ED318E")
    default: return .white.opacity(0.3)
    }
  }

  // MARK: - Step Views

  var idleView: some View {
    VStack(spacing: 24) {
      Spacer().frame(height: 60)
      Image(systemName: "waveform")
        .font(.system(size: 48))
        .foregroundColor(Color(hex: "ED318E").opacity(0.6))
      Text("SELECT A CLIP IN FCP")
        .font(.system(size: 14, weight: .bold))
        .foregroundColor(.white.opacity(0.6))
        .tracking(2)
      Text("Then hit transcribe to generate\nword-synced captions")
        .font(.system(size: 13))
        .foregroundColor(.white.opacity(0.3))
        .multilineTextAlignment(.center)
      Button(action: startTranscription) {
        Text("Transcribe")
          .font(.system(size: 15, weight: .bold))
          .foregroundColor(.white)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 14)
          .background(Color(hex: "ED318E"))
          .cornerRadius(10)
      }
      .buttonStyle(.plain)
      Spacer().frame(height: 60)
    }
  }

  var transcribingView: some View {
    VStack(spacing: 16) {
      Spacer().frame(height: 80)
      ProgressView(value: whisperService.transcriptionProgress)
        .tint(Color(hex: "ED318E"))
      Text("TRANSCRIBING...")
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.4))
        .tracking(2)
      Text("\(Int(whisperService.transcriptionProgress * 100))%")
        .font(.system(size: 32, weight: .black, design: .monospaced))
        .foregroundColor(.white)
      Spacer().frame(height: 80)
    }
  }

  var dropButton: some View {
    Button(action: proceedToDrop) {
      HStack {
        Image(systemName: "arrow.down.to.line")
        Text("Drop into Timeline")
          .font(.system(size: 15, weight: .bold))
      }
      .foregroundColor(.white)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 14)
      .background(Color(hex: "ED318E"))
      .cornerRadius(10)
    }
    .buttonStyle(.plain)
  }

  var droppingView: some View {
    VStack(spacing: 16) {
      Spacer().frame(height: 80)
      ProgressView()
        .tint(Color(hex: "ED318E"))
      Text("DROPPING CAPTIONS...")
        .font(.system(size: 11, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.4))
        .tracking(2)
      Spacer().frame(height: 80)
    }
  }

  var doneView: some View {
    VStack(spacing: 20) {
      Spacer().frame(height: 60)
      Image(systemName: "checkmark.circle.fill")
        .font(.system(size: 56))
        .foregroundColor(Color(hex: "ED318E"))
      Text("CAPTIONS DROPPED")
        .font(.system(size: 16, weight: .black))
        .foregroundColor(.white)
        .tracking(2)
      Text("Check your FCP timeline")
        .font(.system(size: 13))
        .foregroundColor(.white.opacity(0.4))
      Button(action: {
        currentStep = .idle
        words = []
        translatedWords = []
        errorMessage = nil
      }) {
        Text("Start Over")
          .font(.system(size: 14, weight: .medium))
          .foregroundColor(.white.opacity(0.6))
          .padding(.horizontal, 24)
          .padding(.vertical, 10)
          .background(Color.white.opacity(0.08))
          .cornerRadius(8)
      }
      .buttonStyle(.plain)
      Spacer().frame(height: 60)
    }
  }

  // MARK: - Actions

  func startTranscription() {
    currentStep = .transcribing
    errorMessage = nil
    Task {
      do {
        let extractor = AudioExtractor()
        // TODO: Get audio URL from FCP selection via extension API
        let audioURL = URL(fileURLWithPath: "/path/to/selected/clip.mov")
        let wavURL = try await extractor.extractWAV(from: audioURL)
        words = try await whisperService.transcribe(audioURL: wavURL, language: selectedLanguage)
        currentStep = .editing
      } catch {
        errorMessage = error.localizedDescription
        currentStep = .idle
      }
    }
  }

  func proceedToDrop() {
    currentStep = .dropping
    errorMessage = nil
    Task {
      let generator = FCPXMLGenerator()
      let wordsToUse = translatedWords.isEmpty ? words : translatedWords
      let config = FCPXMLGenerator.GenerationConfig(
        words: wordsToUse,
        preset: presetManager.activePreset,
        timelineFrameRate: 29.97,  // TODO: Get from FCP context
        wordsPerGroup: presetManager.activePreset.wordsPerFrame,
        projectName: "DropType_Export",
        eventName: "DropType"
      )

      do {
        let xml = try generator.generate(config: config)
        try dropIntoFCP(xml: xml)
        currentStep = .done
      } catch {
        errorMessage = error.localizedDescription
        currentStep = .editing
      }
    }
  }

  func dropIntoFCP(xml: String) throws {
    // Write FCPXML to temp file
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("DropType_\(UUID().uuidString).fcpxml")
    try xml.write(to: url, atomically: true, encoding: .utf8)

    // TODO: Use FCP extension API to import FCPXML
    // extensionDataSource.importFCPXML(url: url)
  }
}

// MARK: - Color hex extension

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
