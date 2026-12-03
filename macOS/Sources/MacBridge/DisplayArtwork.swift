import SwiftUI

/// A static, monochrome display mark. No raster assets, blur or animation.
struct DisplayArtwork: View {
    var body: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(0.07), lineWidth: 1)
                .frame(width: 192, height: 192)
            Circle()
                .fill(
                    LinearGradient(
                        colors: [.primary.opacity(0.045), .clear],
                        startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .overlay {
                    Circle().strokeBorder(.primary.opacity(0.14), lineWidth: 1)
                }
                .frame(width: 146, height: 146)
            Image(systemName: "display")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.primary)
        }
        .frame(height: 195)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}
