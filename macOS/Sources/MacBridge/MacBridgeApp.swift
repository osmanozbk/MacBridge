import SwiftUI

@main
struct MacBridgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("MacBridge", id: "control") {
            ControlView(session: appDelegate.session)
        }
        .defaultSize(width: 480, height: 620)
        MenuBarExtra("MacBridge", systemImage: "display.2") {
            StatusMenu(session: appDelegate.session)
        }
        .menuBarExtraStyle(.menu)
    }
}
