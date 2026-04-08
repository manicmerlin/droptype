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

  init(words: [TranscriptWord], translatedWords: [TranscriptWord]? = nil, language: String = "en") {
    self.id = UUID()
    self.words = words
    self.translatedWords = translatedWords
    self.language = language
  }
}
