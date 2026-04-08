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
        modelRepo: "argmaxinc/whisperkit-coreml",
        verbose: false
      )

      whisperKit = try await WhisperKit(config)
    } catch {
      self.error = error.localizedDescription
    }

    isLoading = false
  }

  func transcribe(audioURL: URL, language: String = "en") async throws -> [TranscriptWord] {
    if whisperKit == nil {
      await loadModel()
      guard whisperKit != nil else {
        throw TranscriptionError.modelNotLoaded
      }
    }

    transcriptionProgress = 0

    // Run transcription with word-level timestamps
    let options = DecodingOptions(
      verbose: false,
      language: language == "auto" ? nil : language,
      wordTimestamps: true           // CRITICAL: word-level timing
    )

    guard let kit = whisperKit else { throw TranscriptionError.modelNotLoaded }
    nonisolated(unsafe) let unsafeKit = kit
    let results = try await unsafeKit.transcribe(
      audioPath: audioURL.path,
      decodeOptions: options
    )

    // Flatten all segments -> words
    var words: [TranscriptWord] = []
    for result in results {
      for segment in result.segments {
        guard let segmentWords = segment.words else { continue }
        for timing in segmentWords {
          let word = TranscriptWord(
            text: timing.word.trimmingCharacters(in: CharacterSet.whitespaces),
            startTime: Double(timing.start),
            endTime: Double(timing.end),
            confidence: timing.probability
          )
          if !word.text.isEmpty {
            words.append(word)
          }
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
