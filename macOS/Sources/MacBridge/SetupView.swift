import SwiftUI

struct SetupView: View {
    let permissionGranted: Bool
    let requestPermission: () -> Void
    let chooseScreen: () -> Void
    let canChooseScreen: Bool
    @AppStorage("appearancePreference") private var appearancePreference = "system"
    @AppStorage("appLanguage") private var appLanguage = "en"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.s("Your second display in three steps")).font(.title2.weight(.semibold))
                    Text(AppInfo.versionLabel).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "display.2").font(.largeTitle).foregroundStyle(.tint).accessibilityHidden(true)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    step(
                        title: L10n.s("1. Allow screen recording on your Mac"),
                        text:
                            L10n.s("MacBridge only shares the virtual display it creates. It does not capture your physical display or save video to a file.")
                    )
                    if permissionGranted {
                        Label(L10n.s("Screen recording permission ready"), systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.secondary)
                    } else {
                        Button(L10n.s("Allow screen recording…"), action: requestPermission)
                        Text(L10n.s("macOS may ask you to reopen the app after granting permission."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Divider()
                    step(
                        title: L10n.s("2. Open the Windows receiver"),
                        text: L10n.s("Connect both computers to the same local network. On first use, choose “Pair with Mac…” on Windows."))
                    step(
                        title: L10n.s("3. Add your display"),
                        text:
                            L10n.s("Choose “Add display…” on your Mac and select your computer. Compare and approve the short code on both screens the first time. No code is needed next time.")
                    )
                    Divider()
                    Picker(L10n.s("Language"), selection: $appLanguage) {
                        Text(verbatim: "English").tag("en")
                        Text(verbatim: "Türkçe").tag("tr")
                    }
                    if L10n.normalizedLanguage(appLanguage) != L10n.languageCode {
                        Text(L10n.s("Restart MacBridge to apply the language change."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Picker(L10n.s("Appearance"), selection: $appearancePreference) {
                        Text(L10n.s("System")).tag("system")
                        Text(L10n.s("Light")).tag("light")
                        Text(L10n.s("Dark")).tag("dark")
                    }.pickerStyle(.segmented)
                    Label(L10n.s("If the connection cannot be found"), systemImage: "wifi.exclamationmark").font(.headline)
                    Text(
                        L10n.s("Check that the Windows receiver is open and both computers are on the same network. Allow MacBridge if macOS asks for local network access, then search again.")
                    )
                    .foregroundStyle(.secondary)
                    Text(
                        L10n.s("Stopping the stream removes the virtual display. After a lock, sleep or disconnection, choose “Add display…” again to resume.")
                    )
                    .foregroundStyle(.secondary)
                    Text(L10n.s("MacBridge stays in the menu bar when you close the window. Choose Quit in the menu to exit the app."))
                        .foregroundStyle(.secondary)
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Text(L10n.s("Video is sent only to your paired receiver."))
                    .font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button(L10n.s("Close")) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(L10n.s("Add display…"), action: chooseScreen)
                    .nativeActionStyle(prominent: true)
                    .disabled(!permissionGranted || !canChooseScreen)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .preferredColorScheme(appearancePreference == "light" ? .light : appearancePreference == "dark" ? .dark : nil)
        .padding(24)
        .frame(minWidth: 420, idealWidth: 480, maxWidth: 600, minHeight: 420, idealHeight: 560)
    }

    private func step(title: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}
