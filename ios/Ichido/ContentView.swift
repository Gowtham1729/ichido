import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Ichido")
            .font(.largeTitle)
            .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    ContentView()
}
