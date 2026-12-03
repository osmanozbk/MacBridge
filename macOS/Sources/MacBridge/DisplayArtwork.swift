import SwiftUI

/// Static vector illustration. No raster asset, blur, timeline or animation.
struct DisplayArtwork: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.04), lineWidth: 1).frame(width: 192, height: 192)
            Circle().stroke(.primary.opacity(0.05), lineWidth: 1).frame(width: 146, height: 146)
            HStack(alignment: .center, spacing: 14) {
                VStack(spacing: 0) {
                    screen(width: 100, height: 68)
                        .overlay(alignment: .top) {
                            Capsule().fill(.black.opacity(0.8)).frame(width: 22, height: 3).padding(.top, 2)
                        }
                    UnevenRoundedRectangle(bottomLeadingRadius: 7, bottomTrailingRadius: 7)
                        .fill(LinearGradient(colors: [.gray.opacity(0.75), .gray.opacity(0.3)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 116, height: 5)
                }
                Image(systemName: "wifi")
                    .font(.system(size: 23, weight: .medium))
                    .foregroundStyle(.blue)
                VStack(spacing: 0) {
                    screen(width: 126, height: 83)
                    Rectangle().fill(.gray.opacity(0.7)).frame(width: 7, height: 12)
                    Capsule().fill(.gray.opacity(0.7)).frame(width: 44, height: 4)
                }
            }
        }
        .frame(height: 195)
        .frame(maxWidth: .infinity)
        .accessibilityHidden(true)
    }

    private func screen(width: CGFloat, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.12, green: 0.19, blue: 0.38),
                        Color(red: 0.28, green: 0.44, blue: 0.77),
                        Color(red: 0.04, green: 0.07, blue: 0.17),
                    ],
                    startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .overlay(alignment: .bottomTrailing) {
                Ellipse().fill(Color(red: 0.025, green: 0.045, blue: 0.12))
                    .frame(width: width * 1.35, height: height * 1.15)
                    .offset(x: width * 0.32, y: height * 0.6)
            }
            .clipShape(.rect(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6).strokeBorder(
                    colorScheme == .dark ? .white.opacity(0.4) : .black.opacity(0.5), lineWidth: 2)
            )
            .frame(width: width, height: height)
    }
}
