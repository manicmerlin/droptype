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

    let preset = config.preset
    let fontName = preset.fontName
    let fontSize = Int(preset.fontSize)
    let inactiveColor = preset.inactiveWordHex

    // Build text elements for each word in the group
    let textElements = group.enumerated().map { i, word in
      generateWordElement(
        word: word,
        index: i,
        groupStart: first.startTime,
        groupEnd: last.endTime,
        fontName: fontName,
        fontSize: fontSize,
        activeColor: preset.activeWordHex,
        inactiveColor: inactiveColor,
        fps: fps
      )
    }.joined(separator: "\n")

    return """
    <title name="DropType_\(xmlEscape(group.map { $0.text }.joined(separator: "_")))"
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
    let displayText: String
    // Apply text transform based on preset would go here
    displayText = word.text.uppercased()

    return """
    <text-style ref="ts_word_\(index)">\(xmlEscape(displayText)) </text-style>
    """
    // NOTE: Full keyframe animation for color switching requires Motion template approach
    // See Motion template integration for production-quality word-by-word highlights
  }

  // MARK: - Time helpers

  private func fcpTime(_ seconds: Double, fps: Double) -> String {
    let timebase = Int(fps * 100)
    let frames = Int(seconds * fps * 100)
    return "\(frames)/\(timebase)s"
  }

  private func frameDuration(_ fps: Double) -> String {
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
    let halfHeight = 960.0  // 1920/2
    return halfHeight - (pct * 1920.0)
  }

  private func generateFontResource(_ preset: BrandPreset) -> String {
    return "<!-- Font: \(xmlEscape(preset.fontName)) -->"
  }

  private func xmlEscape(_ str: String) -> String {
    str.replacingOccurrences(of: "&", with: "&amp;")
       .replacingOccurrences(of: "<", with: "&lt;")
       .replacingOccurrences(of: ">", with: "&gt;")
       .replacingOccurrences(of: "\"", with: "&quot;")
  }
}
