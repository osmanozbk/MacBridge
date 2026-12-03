import SwiftUI

/// A static display medallion, rendered with native shapes and SF Symbols.
struct DisplayArtwork: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    var body: some View {
        ZStack {
            Circle()
                .stroke(.primary.opacity(contrast == .increased ? 0.35 : 0.10), lineWidth: 1)
                .frame(width: 164, height: 164)
            Circle()
                .fill(RadialGradient(colors: [.primary.opacity(scheme == .dark ? 0.085 : 0.035), .clear],
                                     center: .topLeading, startRadius: 0, endRadius: 145))
                .overlay {
                    Circle().strokeBorder(
                        LinearGradient(colors: [.primary.opacity(0.36), .primary.opacity(0.07), .primary.opacity(0.18)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
                }
                .frame(width: 128, height: 128)
            Image(systemName: "display")
                .font(.system(size: 33, weight: .light)).foregroundStyle(.primary)
        }
        .frame(height: 168).frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }
}
