# Language support — 0.1.10

Both apps default to English, regardless of the system language. Turkish is available as **Türkçe**. The selection is saved per user and applied on the next launch. Changing it does not stop or restart an active stream. Operating-system permission dialogs can still follow the OS language.

## User controls

- **Mac:** open **Setup and help**, then choose **Language**.
- **Windows:** use the language selector in the window header.
- Restart MacBridge to apply the change. An unknown or damaged preference falls back to English.

The Mac stores `appLanguage` in its own UserDefaults domain. Windows uses `LocalApplicationData/MacBridge/language.json`. These settings do not change pairing, certificates, OS language or network permissions.

## Resources

macOS uses `en.lproj` and `tr.lproj` string tables copied into the app by `scripts/build-macos.sh`. The `L10n` helper selects a Foundation bundle once per process. Its interpolation wrapper keeps values separate from translation keys, so a device name or error value cannot become a format template.

Windows uses neutral English `Strings.resx` and the Turkish `Strings.tr.resx` satellite resource assembly. `ResourceManager` handles lookup and fallback. XAML uses a small `TranslateExtension`; C# uses `L10n.S` for literals and `L10n.F` for interpolated messages. The .NET UI culture follows the selected language. Only English and Turkish satellite resources are published.

Normal UI, pairing prompts, help, accessibility labels and app-owned error messages have localized resources. Developer diagnostics are also translated. Certificate subject names, discovery/protocol identifiers, JSON field names and command-line flags remain stable English technical values. Native bridge errors are English internally and localized at the Swift boundary. Third-party and OS error details may retain their original language.

## Runtime cost

Language resources are loaded on demand and the selection is fixed until relaunch. No timer, device scan, network request, new runtime package or frame queue is added. Windows per-frame timing stages remain constant English identifiers; they are localized only when a diagnostic description is produced. Media frames never enter the localization or UI state paths. No new CPU, RAM or battery measurements are claimed for this change.

## Validation

The Swift tests check English fallback, matching catalog keys/placeholders, Turkish interpolation and values containing format-like text. .NET checks cover English defaults, Turkish and regional fallback, resource fallback for an unsupported language, interpolation and recovery from malformed/oversized preference files. Existing video framing and listener tests remain in use.

Validation completed on December 4–5, 2026:

- Swift: 41 registered tests in 16 suites; 25 passed and 16 opt-in hardware/display/identity/interop checks were skipped. The three localization checks passed.
- .NET: English/Turkish/fallback resources, safe interpolation, preference recovery and video framing/timing checks passed. The legacy identity helper builds with its shared localization resources; it was not run against the user's Keychain.
- Python: six default checks passed; two opt-in checks also passed against the real 0.1.10 bundle in temporary folders. Missing language files are rejected even under Python optimization.
- Mac: English and Turkish home/help views were inspected, language application after relaunch verified, and the preference restored to English. No streaming or permission change was needed.
- Windows [CI 47408170188](https://github.com/osmanozbk/MacBridge/actions/runs/47408170188), `56d29b9`, passed native/WPF, resource/protocol, layout/keyboard and Setup/ZIP install–reinstall–uninstall with the Turkish satellite assembly. Turkish UI on the user's physical Windows device was not separately inspected.
- The rebuilt Mac app and DMG were accepted by Apple, stapled and validated. ZIP languages/signature/ticket, manifest hashes, temporary installation and Gatekeeper passed. [Submission details](installation-release.md).

All tracked Markdown documents are English, including historical records. Turkish character fixtures, translated resource tables and the language's own name remain intentional exceptions. No new performance or battery result is claimed.

Sources read on December 4, 2026: [Apple Bundle string lookup](https://developer.apple.com/documentation/foundation/bundle/localizedstring(forkey:value:table:)) and [Microsoft .NET resources](https://learn.microsoft.com/en-us/dotnet/core/extensions/resources). The implementation uses existing platform resource systems; macOS 14 remains the deployment target.
