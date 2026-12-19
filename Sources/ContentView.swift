import SwiftUI

struct ContentView: View {
    @State private var showMessage = false

    var body: some View {
        VStack(spacing: 22) {
            Text("🚀")
                .font(.system(size: 72))
            Text("你好，世界！")
                .font(.largeTitle)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            Text("这是我的第一个 iOS App")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if showMessage {
                Text("恭喜！你的 App 已经成功上架到 TestFlight 🎉")
                    .font(.body)
                    .padding()
                    .background(Color(red: 0.1843, 0.5020, 0.9294, opacity: 0.12))
                    .cornerRadius(14)
                    .transition(.scale.combined(with: .opacity))
            }

            Button("点我一下") {
                withAnimation { showMessage.toggle() }
            }
            .buttonStyle(.borderedProminent)
            .tint(Color(red: 0.1843, 0.5020, 0.9294))
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 0.1843, 0.5020, 0.9294, opacity: 0.05).ignoresSafeArea())
    }
}

#Preview {
    ContentView()
}
