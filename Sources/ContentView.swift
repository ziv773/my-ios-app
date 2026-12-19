import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "app.badge.checkmark")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("Hello, iOS!")
                .font(.largeTitle)
                .fontWeight(.semibold)
            Text("从 Windows 编译、签名、上架 App Store")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}

#Preview {
    ContentView()
}
