import SwiftUI

/// Synthetic developer fixture for local capture and video validation.
struct DiagnosticPatternView: View {
    let frameRate: Int
    var isStatic = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / Double(frameRate), paused: isStatic)) { timeline in
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
                let fraction = isStatic ? 0.5 : timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2) / 2
                let bar = CGRect(x: fraction * max(0, size.width - 120), y: 100, width: 120, height: max(40, size.height - 200))
                context.fill(Path(bar), with: .color(.white))
            }
        }
        // Keep constant text outside the per-frame immediate-mode renderer.
        .overlay(alignment: .top) {
            Text(L10n.s("MacBridge · \(frameRate) FPS validation"))
                .font(.largeTitle)
                .foregroundStyle(.cyan)
                .padding(.top, 28)
        }
    }
}
