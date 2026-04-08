import SwiftUI

struct BrandPresetView: View {
  @ObservedObject var presetManager: PresetManager
  @State private var newPresetName = ""
  @State private var isAdding = false

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Text("BRAND PRESETS")
          .font(.system(size: 10, weight: .medium, design: .monospaced))
          .foregroundColor(.white.opacity(0.4))
          .tracking(2)
        Spacer()
        if presetManager.canAddPreset {
          Button(action: { isAdding = true }) {
            Image(systemName: "plus")
              .font(.system(size: 12, weight: .bold))
              .foregroundColor(Color(hex: "ED318E"))
          }
          .buttonStyle(.plain)
        }
      }

      if isAdding {
        HStack(spacing: 8) {
          TextField("Preset name", text: $newPresetName)
            .textFieldStyle(.plain)
            .font(.system(size: 13))
            .foregroundColor(.white)
            .padding(8)
            .background(Color.white.opacity(0.06))
            .cornerRadius(6)
          Button("Save") {
            guard !newPresetName.isEmpty else { return }
            var preset = presetManager.activePreset
            preset.id = UUID()
            preset.name = newPresetName
            presetManager.addPreset(preset)
            newPresetName = ""
            isAdding = false
          }
          .font(.system(size: 12, weight: .bold))
          .foregroundColor(Color(hex: "ED318E"))
          .buttonStyle(.plain)
          Button("Cancel") {
            isAdding = false
            newPresetName = ""
          }
          .font(.system(size: 12))
          .foregroundColor(.white.opacity(0.4))
          .buttonStyle(.plain)
        }
      }

      ForEach(presetManager.presets) { preset in
        HStack {
          // Color swatch
          HStack(spacing: 4) {
            Circle().fill(Color(hex: preset.activeWordHex)).frame(width: 12, height: 12)
            Circle().fill(Color(hex: preset.inactiveWordHex)).frame(width: 12, height: 12)
          }

          Text(preset.name)
            .font(.system(size: 13, weight: presetManager.activePresetID == preset.id ? .bold : .regular))
            .foregroundColor(presetManager.activePresetID == preset.id ? .white : .white.opacity(0.5))

          Spacer()

          Text(preset.fontName)
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.white.opacity(0.25))

          if presetManager.activePresetID == preset.id {
            Image(systemName: "checkmark.circle.fill")
              .foregroundColor(Color(hex: "ED318E"))
              .font(.system(size: 14))
          }
        }
        .padding(10)
        .background(
          presetManager.activePresetID == preset.id
            ? Color(hex: "ED318E").opacity(0.08)
            : Color.white.opacity(0.03)
        )
        .cornerRadius(8)
        .onTapGesture {
          presetManager.activePresetID = preset.id
        }
        .contextMenu {
          if preset.id != presetManager.presets.first?.id {
            Button("Delete", role: .destructive) {
              presetManager.deletePreset(preset.id)
            }
          }
        }
      }
    }
  }
}
