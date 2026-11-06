import SwiftUI

@main
struct MacBridgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("MacBridge", systemImage: "display.2") {
            StatusMenu(session: appDelegate.session)
        }
        .menuBarExtraStyle(.menu)
    }
}
