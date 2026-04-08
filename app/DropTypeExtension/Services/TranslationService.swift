import Foundation
import NaturalLanguage

class TranslationService {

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
    return alignTranslatedWords(
      originalWords: words,
      translatedText: translatedText,
      language: target
    )
  }

  @available(macOS 15, *)
  private func translateWithApple(text: String, source: String, target: String) async throws -> String {
    // Uses Apple's on-device Translation framework
    // Import Translation module when building for macOS 15+
    // let session = TranslationSession(source: source, target: target)
    // let response = try await session.translate(text)
    // return response.targetText

    // Placeholder until Translation framework is linked
    throw TranslationError.unavailable
  }

  private func translateWithLibre(text: String, source: String, target: String) async throws -> String {
    // LibreTranslate self-hosted or free endpoint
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
