import SwiftUI

/// System-owned control material; older supported macOS versions keep native bordered buttons.
struct NativeActionStyle: ViewModifier {
    var prominent = false

    @ViewBuilder
    func body(content: Content) -> some View {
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
    func nativeActionStyle(prominent: Bool = false) -> some View {
        modifier(NativeActionStyle(prominent: prominent))
    }
}
