import SwiftUI

struct TranscriptEditorView: View {
  @Binding var words: [TranscriptWord]
  @Binding var translatedWords: [TranscriptWord]
  @Binding var selectedLanguage: String

  @State private var editingWordID: UUID?
  @State private var editText: String = ""

  private nonisolated(unsafe) let translationService = TranslationService()
  @State private var isTranslating = false

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      // Section header
      HStack {
        Text("TRANSCRIPT")
          .font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(.white.opacity(0.4))
          .tracking(2)
        Spacer()
        Text("\(words.count) words")
          .font(.system(size: 10, design: .monospaced))
          .foregroundColor(.white.opacity(0.25))
      }

      // Word flow editor
      FlowLayout(spacing: 4) {
        ForEach(words) { word in
          wordChip(word)
        }
      }
      .padding(12)
      .background(Color.white.opacity(0.04))
      .cornerRadius(8)

      // Translation controls
      translationControls

      // Translated output
      if !translatedWords.isEmpty {
        VStack(alignment: .leading, spacing: 8) {
          Text("TRANSLATION")
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundColor(.white.opacity(0.4))
            .tracking(2)
          FlowLayout(spacing: 4) {
            ForEach(translatedWords) { word in
              Text(word.text)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Color(hex: "ED318E").opacity(0.1))
                .cornerRadius(4)
            }
          }
          .padding(12)
          .background(Color.white.opacity(0.04))
          .cornerRadius(8)
        }
      }
    }
  }

  func wordChip(_ word: TranscriptWord) -> some View {
    Group {
      if editingWordID == word.id {
        TextField("", text: $editText, onCommit: {
          if let idx = words.firstIndex(where: { $0.id == word.id }) {
            words[idx].text = editText
            words[idx].isEdited = true
          }
          editingWordID = nil
        })
        .textFieldStyle(.plain)
        .font(.system(size: 13, weight: .medium))
        .foregroundColor(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(Color(hex: "ED318E").opacity(0.2))
        .cornerRadius(4)
        .frame(minWidth: 40)
      } else {
        Text(word.text)
          .font(.system(size: 13, weight: word.isEdited ? .bold : .medium))
          .foregroundColor(confidenceColor(word.confidence))
          .padding(.horizontal, 6)
          .padding(.vertical, 3)
          .background(word.isEdited ? Color(hex: "ED318E").opacity(0.1) : Color.white.opacity(0.06))
          .cornerRadius(4)
          .onTapGesture {
            editingWordID = word.id
            editText = word.text
          }
      }
    }
  }

  var translationControls: some View {
    HStack(spacing: 12) {
      Text("TRANSLATE")
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.4))
        .tracking(2)

      Picker("", selection: $selectedLanguage) {
        Text("None").tag("en")
        ForEach(translationService.supportedLanguages, id: \.code) { lang in
          Text(lang.name).tag(lang.code)
        }
      }
      .frame(width: 140)

      if selectedLanguage != "en" {
        Button(action: translateWords) {
          if isTranslating {
            ProgressView().scaleEffect(0.7)
          } else {
            Text("Translate")
              .font(.system(size: 12, weight: .bold))
          }
        }
        .disabled(isTranslating)
        .buttonStyle(.plain)
        .foregroundColor(Color(hex: "ED318E"))
      }
    }
  }

  func translateWords() {
    guard selectedLanguage != "en" else { return }
    isTranslating = true
    Task {
      do {
        translatedWords = try await translationService.translate(
          words: words,
          from: "en",
          to: selectedLanguage
        )
      } catch {
        // Translation failed — keep original
      }
      isTranslating = false
    }
  }

  func confidenceColor(_ confidence: Float) -> Color {
    if confidence >= 0.9 { return .white }
    if confidence >= 0.7 { return .white.opacity(0.7) }
    return .orange
  }
}

// MARK: - Flow Layout for word chips

struct FlowLayout: Layout {
  var spacing: CGFloat = 4

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let result = arrange(proposal: proposal, subviews: subviews)
    return result.size
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let result = arrange(proposal: proposal, subviews: subviews)
    for (index, position) in result.positions.enumerated() {
      subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
    }
  }

  private func arrange(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
    let maxWidth = proposal.width ?? .infinity
    var positions: [CGPoint] = []
    var x: CGFloat = 0
    var y: CGFloat = 0
    var rowHeight: CGFloat = 0

    for subview in subviews {
      let size = subview.sizeThatFits(.unspecified)
      if x + size.width > maxWidth, x > 0 {
        x = 0
        y += rowHeight + spacing
        rowHeight = 0
      }
      positions.append(CGPoint(x: x, y: y))
      rowHeight = max(rowHeight, size.height)
      x += size.width + spacing
    }

    return (CGSize(width: maxWidth, height: y + rowHeight), positions)
  }
}
