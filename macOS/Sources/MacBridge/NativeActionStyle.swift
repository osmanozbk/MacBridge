import SwiftUI

/// System-owned control material; older supported macOS versions keep native bordered buttons.
struct NativeActionStyle: ViewModifier {
    var prominent = false
    var monochrome = false
    @Environment(\.colorScheme) private var scheme

    @ViewBuilder
    func body(content: Content) -> some View {
        if monochrome {
            styled(content).tint(scheme == .dark ? Color.white : Color.black).foregroundStyle(scheme == .dark ? Color.black : Color.white)
        } else { styled(content) }
    }

    @ViewBuilder
    private func styled(_ content: Content) -> some View {
        if #available(macOS 26.0, *) {
            if prominent {
                content.buttonStyle(.glassProminent)
            } else {
                content.buttonStyle(.glass)
            }
        } else {
            if prominent {
                content.buttonStyle(.borderedProminent)
            } else {
                content.buttonStyle(.bordered)
            }
        }
    }
}

extension View {
    func nativeActionStyle(prominent: Bool = false, monochrome: Bool = false) -> some View {
        modifier(NativeActionStyle(prominent: prominent, monochrome: monochrome))
    }
}
