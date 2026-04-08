import SwiftUI

struct StylePickerView: View {
  @ObservedObject var presetManager: PresetManager
  @ObservedObject var fontManager: FontManager

  @State private var isExpanded = true

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      // Section header
      Button(action: { withAnimation { isExpanded.toggle() } }) {
        HStack {
          Text("STYLE")
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundColor(.white.opacity(0.4))
            .tracking(2)
          Spacer()
          Image(systemName: "chevron.down")
            .foregroundColor(.white.opacity(0.3))
            .rotationEffect(.degrees(isExpanded ? 0 : -90))
        }
      }
      .buttonStyle(.plain)

      if isExpanded {
        // Preset selector
        presetSelector

        // Caption style
        captionStylePicker

        // Font picker
        FontPickerView(fontManager: fontManager)

        // Color controls
        colorControls

        // Words per frame
        wordsPerFrameSlider

        // Y position
        yPositionSlider
      }
    }
    .padding(16)
    .background(Color.white.opacity(0.04))
    .cornerRadius(12)
  }

  var presetSelector: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("PRESET")
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.3))
      ScrollView(.horizontal, showsIndicators: false) {
        HStack(spacing: 8) {
          ForEach(presetManager.presets) { preset in
            Button(action: { presetManager.activePresetID = preset.id }) {
              Text(preset.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(presetManager.activePresetID == preset.id ? .white : .white.opacity(0.4))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                  presetManager.activePresetID == preset.id
                    ? Color(hex: "ED318E").opacity(0.3)
                    : Color.white.opacity(0.06)
                )
                .cornerRadius(8)
                .overlay(
                  RoundedRectangle(cornerRadius: 8)
                    .stroke(
                      presetManager.activePresetID == preset.id
                        ? Color(hex: "ED318E").opacity(0.5)
                        : Color.clear,
                      lineWidth: 0.5
                    )
                )
            }
            .buttonStyle(.plain)
          }
        }
      }
    }
  }

  var captionStylePicker: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("CAPTION STYLE")
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.3))
      HStack(spacing: 8) {
        ForEach(CaptionStyleType.allCases, id: \.self) { style in
          Button(action: {
            var updated = presetManager.activePreset
            updated.captionStyle = style
            presetManager.updateActive(updated)
          }) {
            VStack(spacing: 6) {
              stylePreview(style)
              Text(style.rawValue.capitalized)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(
                  presetManager.activePreset.captionStyle == style
                    ? Color(hex: "ED318E")
                    : .white.opacity(0.4)
                )
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
              presetManager.activePreset.captionStyle == style
                ? Color(hex: "ED318E").opacity(0.1)
                : Color.white.opacity(0.04)
            )
            .cornerRadius(8)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }

  @ViewBuilder
  func stylePreview(_ style: CaptionStyleType) -> some View {
    HStack(spacing: 2) {
      switch style {
      case .highlight:
        Text("DROP").font(.system(size: 10, weight: .black)).foregroundColor(Color(hex: "ED318E"))
        Text("TYPE").font(.system(size: 10, weight: .black)).foregroundColor(.white)
      case .block:
        Text("DROP").font(.system(size: 10, weight: .black)).foregroundColor(.white)
          .padding(.horizontal, 4).padding(.vertical, 2)
          .background(Color(hex: "ED318E")).cornerRadius(3)
        Text("TYPE").font(.system(size: 10, weight: .black)).foregroundColor(.white)
          .padding(.horizontal, 4).padding(.vertical, 2)
          .background(Color.white.opacity(0.15)).cornerRadius(3)
      case .outline:
        Text("DROP").font(.system(size: 10, weight: .black)).foregroundColor(Color(hex: "ED318E"))
          .overlay(
            Text("DROP").font(.system(size: 10, weight: .black))
              .foregroundColor(.clear)
          )
        Text("TYPE").font(.system(size: 10, weight: .black)).foregroundColor(.white.opacity(0.5))
      }
    }
  }

  var colorControls: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("COLORS")
        .font(.system(size: 10, weight: .medium, design: .monospaced))
        .foregroundColor(.white.opacity(0.3))
      HStack(spacing: 12) {
        ColorPicker("Active", selection: activeColorBinding)
          .font(.system(size: 12))
          .foregroundColor(.white.opacity(0.6))
        ColorPicker("Inactive", selection: inactiveColorBinding)
          .font(.system(size: 12))
          .foregroundColor(.white.opacity(0.6))
      }
    }
  }

  var activeColorBinding: Binding<Color> {
    Binding(
      get: { Color(hex: presetManager.activePreset.activeWordHex) },
      set: { newColor in
        var updated = presetManager.activePreset
        updated.activeWordHex = newColor.toHex()
        presetManager.updateActive(updated)
      }
    )
  }

  var inactiveColorBinding: Binding<Color> {
    Binding(
      get: { Color(hex: presetManager.activePreset.inactiveWordHex) },
      set: { newColor in
        var updated = presetManager.activePreset
        updated.inactiveWordHex = newColor.toHex()
        presetManager.updateActive(updated)
      }
    )
  }

  var wordsPerFrameSlider: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("WORDS PER FRAME")
          .font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(.white.opacity(0.3))
        Spacer()
        Text("\(presetManager.activePreset.wordsPerFrame)")
          .font(.system(size: 12, weight: .bold, design: .monospaced))
          .foregroundColor(Color(hex: "ED318E"))
      }
      Slider(
        value: Binding(
          get: { Double(presetManager.activePreset.wordsPerFrame) },
          set: { val in
            var updated = presetManager.activePreset
            updated.wordsPerFrame = Int(val)
            presetManager.updateActive(updated)
          }
        ),
        in: 1...5,
        step: 1
      )
      .tint(Color(hex: "ED318E"))
    }
  }

  var yPositionSlider: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text("Y POSITION")
          .font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(.white.opacity(0.3))
        Spacer()
        Text("\(Int(presetManager.activePreset.yPositionPercent * 100))%")
          .font(.system(size: 12, weight: .bold, design: .monospaced))
          .foregroundColor(Color(hex: "ED318E"))
      }
      Slider(
        value: Binding(
          get: { presetManager.activePreset.yPositionPercent },
          set: { val in
            var updated = presetManager.activePreset
            updated.yPositionPercent = val
            presetManager.updateActive(updated)
          }
        ),
        in: 0.1...0.95
      )
      .tint(Color(hex: "ED318E"))
    }
  }
}

// MARK: - Color to hex

extension Color {
  func toHex() -> String {
    guard let components = NSColor(self).cgColor.components else { return "#FFFFFF" }
    let r = Int((components[0]) * 255)
    let g = Int((components[safe: 1] ?? 0) * 255)
    let b = Int((components[safe: 2] ?? 0) * 255)
    return String(format: "#%02X%02X%02X", r, g, b)
  }
}

extension Array {
  subscript(safe index: Index) -> Element? {
    indices.contains(index) ? self[index] : nil
  }
}
