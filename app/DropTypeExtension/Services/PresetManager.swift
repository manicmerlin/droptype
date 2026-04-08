import Foundation
import Combine

class PresetManager: ObservableObject {
  @Published var presets: [BrandPreset] = []
  @Published var activePresetID: UUID?

  var activePreset: BrandPreset {
    presets.first { $0.id == activePresetID } ?? BrandPreset.defaultPreset
  }

  private let presetKey = "droptype.presets"
  private let activeKey = "droptype.activePreset"

  init() {
    load()
    if presets.isEmpty {
      presets = [BrandPreset.defaultPreset]
      activePresetID = BrandPreset.defaultPreset.id
      save()
    }
  }

  func save() {
    if let data = try? JSONEncoder().encode(presets) {
      UserDefaults.standard.set(data, forKey: presetKey)
    }
    UserDefaults.standard.set(activePresetID?.uuidString, forKey: activeKey)
  }

  func load() {
    if let data = UserDefaults.standard.data(forKey: presetKey),
       let decoded = try? JSONDecoder().decode([BrandPreset].self, from: data) {
      presets = decoded
    }
    if let idStr = UserDefaults.standard.string(forKey: activeKey) {
      activePresetID = UUID(uuidString: idStr)
    }
  }

  func addPreset(_ preset: BrandPreset) {
    presets.append(preset)
    activePresetID = preset.id
    save()
  }

  func deletePreset(_ id: UUID) {
    presets.removeAll { $0.id == id }
    if activePresetID == id { activePresetID = presets.first?.id }
    save()
  }

  func updateActive(_ updated: BrandPreset) {
    if let idx = presets.firstIndex(where: { $0.id == updated.id }) {
      presets[idx] = updated
      save()
    }
  }

  // Pro check: free tier limited to 1 preset
  // Set by host app based on StoreKit entitlements
  var isPro: Bool = false

  var canAddPreset: Bool {
    return isPro || presets.count < 1
  }
}
