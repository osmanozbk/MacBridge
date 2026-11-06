import SwiftUI

/// Exists only during --validate-capture. It never displays user data.
struct DiagnosticPatternView: View {
    let frameRate: Int

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / Double(frameRate))) { timeline in
            Canvas { context, size in
                context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
                let fraction = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 2) / 2
                let bar = CGRect(x: fraction * max(0, size.width - 120), y: 100, width: 120, height: max(40, size.height - 200))
                context.fill(Path(bar), with: .color(.white))
            }
        }
        // Keep constant text outside the per-frame immediate-mode renderer.
        .overlay(alignment: .top) {
            Text("MacBridge · \(frameRate) FPS doğrulama")
                .font(.largeTitle)
                .foregroundStyle(.cyan)
                .padding(.top, 28)
        }
    }
}
