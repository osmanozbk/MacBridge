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

A cross-build does not verify real WPF layout. Windows CI must check the language selector, localized resource deployment and installer. The Mac app must be rebuilt and notarized again because both the executable and resource seal have changed. Previous 0.1.9 tickets do not cover 0.1.10.

Sources read on December 4, 2026: [Apple Bundle string lookup](https://developer.apple.com/documentation/foundation/bundle/localizedstring(forkey:value:table:)) and [Microsoft .NET resources](https://learn.microsoft.com/en-us/dotnet/core/extensions/resources). The implementation uses existing platform resource systems; macOS 14 remains the deployment target.
