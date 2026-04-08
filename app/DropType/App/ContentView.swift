import SwiftUI

struct ContentView: View {
  @EnvironmentObject var storeManager: StoreManager

  var body: some View {
    ZStack {
      Color(hex: "050505").ignoresSafeArea()

      VStack(spacing: 32) {
        Spacer()

        // Logo
        HStack(spacing: 0) {
          Text("DROP")
            .font(.custom("Montserrat-Black", size: 48))
            .foregroundColor(Color(hex: "ED318E"))
          Text("TYPE")
            .font(.custom("Montserrat-Black", size: 48))
            .foregroundColor(.white)
        }

        Text("Branded AI Captions for Final Cut Pro")
          .font(.system(size: 16, weight: .medium))
          .foregroundColor(.white.opacity(0.5))

        // Instructions
        VStack(spacing: 16) {
          instructionRow(step: "1", text: "Open Final Cut Pro")
          instructionRow(step: "2", text: "Go to Extensions → DropType")
          instructionRow(step: "3", text: "Select a clip and transcribe")
        }
        .padding(24)
        .background(Color.white.opacity(0.04))
        .cornerRadius(12)
        .frame(maxWidth: 400)

        Spacer()

        // Tier status
        HStack(spacing: 8) {
          Circle()
            .fill(storeManager.isStudio ? Color.green : storeManager.isPro ? Color(hex: "ED318E") : Color.white.opacity(0.3))
            .frame(width: 8, height: 8)
          Text(storeManager.isStudio ? "Studio" : storeManager.isPro ? "Pro" : "Free")
            .font(.system(size: 12, weight: .medium, design: .monospaced))
            .foregroundColor(.white.opacity(0.5))
        }

        if !storeManager.isPro {
          Button(action: {}) {
            Text("Upgrade to Pro — $29")
              .font(.system(size: 14, weight: .bold))
              .foregroundColor(.white)
              .padding(.horizontal, 24)
              .padding(.vertical, 12)
              .background(Color(hex: "ED318E"))
              .cornerRadius(8)
          }
          .buttonStyle(.plain)
        }

        Spacer().frame(height: 20)
      }
      .padding(40)
    }
    .preferredColorScheme(.dark)
  }

  func instructionRow(step: String, text: String) -> some View {
    HStack(spacing: 16) {
      Text(step)
        .font(.system(size: 14, weight: .black, design: .monospaced))
        .foregroundColor(Color(hex: "ED318E"))
        .frame(width: 28, height: 28)
        .background(Color(hex: "ED318E").opacity(0.15))
        .cornerRadius(6)
      Text(text)
        .font(.system(size: 14, weight: .medium))
        .foregroundColor(.white.opacity(0.6))
      Spacer()
    }
  }
}
