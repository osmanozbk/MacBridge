import SwiftUI

@main
struct MacBridgeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("MacBridge", id: "control") {
            ControlView(session: appDelegate.session)
                .environment(\.locale, Locale(identifier: L10n.languageCode))
        }
        .defaultSize(width: 440, height: 660)
        MenuBarExtra("MacBridge", systemImage: "display.2") {
            StatusMenu(session: appDelegate.session)
                .environment(\.locale, Locale(identifier: L10n.languageCode))
        }
        .menuBarExtraStyle(.window)
    }
}
