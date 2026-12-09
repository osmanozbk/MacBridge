# Mac installation

Download the Apple Silicon DMG or ZIP from [Releases](https://github.com/osmanozbk/MacBridge/releases). Public Mac packages are Developer ID signed and notarized.

- Open the DMG and drag MacBridge to Applications, or extract the ZIP into Applications / `~/Applications`.
- Quit the running app before updating and replace it at the same location.
- Grant Screen Recording and local network access through macOS when requested. Reopen the app if macOS asks.

Pairing is stored separately in Keychain. No root certificate, .NET SDK or terminal command is needed to use the packaged app. Closing the window leaves the menu-bar app running; use its menu to quit. [Connection guide](personal-use.md).

## Screen permission looks enabled but capture is unavailable

macOS can retain a permission entry for an earlier signing identity. Quit MacBridge, open System Settings → Privacy & Security → Screen & System Audio Recording, and remove only its old entry. Add the installed app from its actual Applications location and enable permission, completing authentication in macOS. Reopen that copy.

Do not edit TCC databases, disable Gatekeeper or reset unrelated apps' permissions. Keep one installed copy and a consistent signing identity. Development builds under a different signature may need their own approval.

## Repeated Keychain prompts after a development build

Older records can allow only the previous app signature. MacBridge's own records are `local.macbridge.receiver-trust.v1`, `local.macbridge.sender-identity.v1`, and the private key under **MacBridge Sender TLS v1**. The key is separate from the public pairing metadata.

For the installed app, **Always Allow** grants access to the specific item; **Allow** is temporary. Enter the login Keychain password only in the macOS dialog. Do not permit all applications, delete the whole Keychain or replace identities just to dismiss a prompt. If renewal is necessary, use Keychain Access to add the installed MacBridge copy only to its own records' allowed-app lists.

## Build and install locally

See [Development](development.md). Build outputs use `build/macos.noindex` to avoid duplicate Spotlight entries. The installer validates a temporary copy before replacing the destination and restores the previous bundle on failure. It refuses a running app or a different application's destination. It does not change Keychain or privacy permissions.

[Package maintenance](installation-release.md).
