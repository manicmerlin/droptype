import SwiftUI

struct FontPickerView: View {
  @ObservedObject var fontManager: FontManager
  @State private var searchQuery = ""
  @State private var isExpanded = false

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      // Header
      Button(action: { withAnimation { isExpanded.toggle() } }) {
        HStack {
          Text("FONT").font(.system(size: 10, weight: .medium)).foregroundColor(.white.opacity(0.4))
          Spacer()
          Text(fontManager.selectedFont?.familyName ?? "Select Font")
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(.white)
          Image(systemName: "chevron.down")
            .foregroundColor(.white.opacity(0.4))
            .rotationEffect(.degrees(isExpanded ? 180 : 0))
        }
        .padding(12)
        .background(Color.white.opacity(0.06))
        .cornerRadius(8)
      }
      .buttonStyle(.plain)

      if isExpanded {
        VStack(spacing: 8) {
          // Search
          HStack {
            Image(systemName: "magnifyingglass").foregroundColor(.white.opacity(0.4))
            TextField("Search fonts...", text: $searchQuery)
              .textFieldStyle(.plain)
              .foregroundColor(.white)
          }
          .padding(10)
          .background(Color.white.opacity(0.06))
          .cornerRadius(8)

          // Font list
          ScrollView {
            LazyVStack(spacing: 0) {
              ForEach(fontManager.filteredFonts(query: searchQuery)) { font in
                FontRow(font: font, isSelected: fontManager.selectedFont?.id == font.id) {
                  fontManager.selectedFont = font
                }
              }
            }
          }
          .frame(height: 280)
          .background(Color.white.opacity(0.04))
          .cornerRadius(8)
        }
      }
    }
  }
}

struct FontRow: View {
  let font: FontManager.FontInfo
  let isSelected: Bool
  let onTap: () -> Void

  var body: some View {
    Button(action: onTap) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          // Live font preview
          Text("DROP TYPE")
            .font(.custom(font.postScriptName, size: 16))
            .foregroundColor(isSelected ? Color(hex: "ED318E") : .white)
          Text(font.displayName)
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.white.opacity(0.4))
        }
        Spacer()
        if isSelected {
          Image(systemName: "checkmark")
            .foregroundColor(Color(hex: "ED318E"))
            .font(.system(size: 12, weight: .bold))
        }
      }
      .padding(.horizontal, 12)
      .padding(.vertical, 10)
      .background(isSelected ? Color(hex: "ED318E").opacity(0.1) : Color.clear)
    }
    .buttonStyle(.plain)
    Divider().background(Color.white.opacity(0.06))
  }
}
