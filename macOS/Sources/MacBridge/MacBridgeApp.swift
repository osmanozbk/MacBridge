import SwiftUI

@main
struct MacBridgeApp: App {
    var body: some Scene {
        MenuBarExtra("MacBridge", systemImage: "display.2") {
            StatusMenu()
        }
        .menuBarExtraStyle(.menu)
    }
}
