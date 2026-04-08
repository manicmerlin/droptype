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
