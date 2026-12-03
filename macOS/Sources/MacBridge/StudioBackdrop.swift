import SwiftUI

/// Static vector scenery. No bitmap, blur, animation or drawing timer.
struct StudioBackdrop: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    var compact = false
    private var dark: Bool { scheme == .dark }

    var body: some View {
        GeometryReader { geometry in
            let diameter = geometry.size.width * (compact ? 1.45 : 1.25)
            ZStack(alignment: .topLeading) {
                (dark ? Color(red: 0.018, green: 0.020, blue: 0.024) : Color(red: 0.97, green: 0.97, blue: 0.96))
                if contrast != .increased && !reduceTransparency {
                    LinearGradient(colors: [dark ? Color.white.opacity(0.025) : Color.white.opacity(0.8), .clear],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle()
                        .fill(RadialGradient(colors: [Color.primary.opacity(dark ? 0.12 : 0.06), Color.primary.opacity(0.008)],
                                             center: .leading, startRadius: 0, endRadius: diameter * 0.7))
                        .overlay { Circle().strokeBorder(Color.primary.opacity(dark ? 0.10 : 0.06), lineWidth: 0.75) }
                        .frame(width: diameter, height: diameter)
                        .offset(x: geometry.size.width * 0.76, y: -diameter * 0.45)
                    Circle()
                        .fill(RadialGradient(colors: [Color.primary.opacity(dark ? 0.075 : 0.035), .clear],
                                             center: .topTrailing, startRadius: 0, endRadius: diameter * 0.8))
                        .overlay { Circle().strokeBorder(Color.primary.opacity(0.055), lineWidth: 0.75) }
                        .frame(width: diameter, height: diameter)
                        .offset(x: -diameter * 0.84, y: geometry.size.height * 0.46)
                }
            }
        }
        .clipped().allowsHitTesting(false).accessibilityHidden(true)
    }
}
