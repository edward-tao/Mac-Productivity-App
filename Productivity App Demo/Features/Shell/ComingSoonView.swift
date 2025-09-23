import SwiftUI

struct ComingSoonView: View {
    var title: String = "Coming Soon"
    var message: String? = nil
    var systemImage: String = "hourglass"

    var body: some View {
        ZStack {
            Color.clear
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 50, weight: .regular))
                    .foregroundStyle(.secondary)
                Text(title)
                    .font(.largeTitle.weight(.semibold))
                if let message {
                    Text(message)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.thinMaterial)
    }
}

#Preview {
    ComingSoonView(message: "This section is under construction.")
        .frame(width: 600, height: 400)
}
