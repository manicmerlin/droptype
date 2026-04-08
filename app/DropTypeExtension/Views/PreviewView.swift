import SwiftUI

struct PreviewView: View {
  let words: [TranscriptWord]
  let preset: BrandPreset

  @State private var currentWordIndex = 0
  @State private var timer: Timer?

  var body: some View {
    VStack(spacing: 0) {
      // Mini preview screen
      ZStack {
        // Dark background simulating video
        Rectangle()
          .fill(
            LinearGradient(
              colors: [Color(hex: "0D0D0D"), Color(hex: "1A0A12")],
              startPoint: .topLeading,
              endPoint: .bottomTrailing
            )
          )

        // Caption at configured Y position
        VStack {
          Spacer()
            .frame(height: CGFloat(preset.yPositionPercent) * 200)
          captionLine
          Spacer()
        }
      }
      .frame(height: 200)
      .cornerRadius(12)
      .overlay(
        RoundedRectangle(cornerRadius: 12)
          .stroke(Color.white.opacity(0.08), lineWidth: 0.5)
      )
    }
    .onAppear { startAnimation() }
    .onDisappear { timer?.invalidate() }
  }

  var captionLine: some View {
    HStack(spacing: 4) {
      let groupStart = currentWordIndex - (currentWordIndex % preset.wordsPerFrame)
      let groupEnd = min(groupStart + preset.wordsPerFrame, words.count)

      if groupStart < words.count {
        ForEach(groupStart..<groupEnd, id: \.self) { i in
          wordView(words[i], isActive: i == currentWordIndex)
        }
      }
    }
  }

  @ViewBuilder
  func wordView(_ word: TranscriptWord, isActive: Bool) -> some View {
    let displayText = preset.textTransform == .uppercase
      ? word.text.uppercased()
      : preset.textTransform == .lowercase
        ? word.text.lowercased()
        : word.text

    switch preset.captionStyle {
    case .highlight:
      Text(displayText)
        .font(.custom(preset.fontName, size: CGFloat(preset.fontSize) * 0.25))
        .foregroundColor(isActive ? Color(hex: preset.activeWordHex) : Color(hex: preset.inactiveWordHex))
        .scaleEffect(isActive ? 1.08 : 1.0)
        .animation(.easeInOut(duration: preset.animationDuration), value: isActive)

    case .block:
      Text(displayText)
        .font(.custom(preset.fontName, size: CGFloat(preset.fontSize) * 0.25))
        .foregroundColor(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(isActive ? Color(hex: preset.activeWordHex) : Color(hex: preset.inactiveWordHex).opacity(0.3))
        .cornerRadius(4)
        .animation(.easeInOut(duration: preset.animationDuration), value: isActive)

    case .outline:
      Text(displayText)
        .font(.custom(preset.fontName, size: CGFloat(preset.fontSize) * 0.25))
        .foregroundColor(isActive ? Color(hex: preset.activeWordHex) : Color(hex: preset.inactiveWordHex))
        .overlay(
          Text(displayText)
            .font(.custom(preset.fontName, size: CGFloat(preset.fontSize) * 0.25))
            .foregroundColor(.clear)
        )
        .animation(.easeInOut(duration: preset.animationDuration), value: isActive)
    }
  }

  func startAnimation() {
    guard !words.isEmpty else { return }
    currentWordIndex = 0
    timer = Timer.scheduledTimer(withTimeInterval: 0.45, repeats: true) { _ in
      currentWordIndex = (currentWordIndex + 1) % words.count
    }
  }
}
