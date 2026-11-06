import AppKit
import SwiftUI

struct StatusMenu: View {
    var body: some View {
        Text("MacBridge")
        Text("Henüz bir ekran bağlantısı yok.")
        Divider()
        Button("Çıkış") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
