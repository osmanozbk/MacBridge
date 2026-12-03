import SwiftUI

@main
struct MacBridgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("MacBridge", id: "control") {
            ControlView(session: appDelegate.session, browserSharing: appDelegate.browserSharing)
        }
        .defaultSize(width: 440, height: 600)
        MenuBarExtra("MacBridge", systemImage: "display.2") {
            StatusMenu(session: appDelegate.session)
        }
        .menuBarExtraStyle(.window)
    }
}
