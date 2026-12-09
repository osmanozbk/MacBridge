# Using MacBridge

The Mac sends video; Windows receives the second display. Use the keyboard and trackpad on the Mac. Windows does not send remote input.

## Open and connect

Open MacBridge from Applications on the Mac and the installed receiver on Windows. Packaged builds do not require an SDK or terminal. Source-build instructions are in the [development guide](development.md) and [Windows guide](../windows/README.md).

1. On first use, choose **Pair with Mac…** on Windows.
2. Choose **Add display…** on the Mac and select the computer. Compare and approve the short code on both screens.
3. On later sessions, choose **Ready to connect** on Windows and **Add display…** on the Mac. No IP address or fingerprint needs to be copied.
4. Move Mac windows to the second desktop. **F11** enters full screen on Windows; **Esc** returns to the window.
5. Choose **Disconnect** on the Mac or **Stop** on Windows. The Mac removes the virtual display too.

One Windows identity is saved at a time. Pairing a different computer replaces the previous record.

The Mac remembers the second display's last position relative to the main display. Arrange it above, below or beside the Mac in macOS Display Settings. Reconnecting restores that position when the main display identity and pixel dimensions match; otherwise placement starts on the right. The stored position is shared by the single saved receiver.

## Permissions and window behavior

Grant screen recording and, when requested, local network access through macOS. Reopen MacBridge if the system asks after a permission change. No certificate file or trusted root needs to be installed on the other computer.

Closing the Mac control window does not quit the app. Reopen it from the menu bar or choose **Quit**. After a lock, sleep or disconnection, streaming does not resume automatically; connect again explicitly.

Appearance is saved as System / Light / Dark in the help sheet. Both apps default to English. Choose **Türkçe** in the Mac help sheet or Windows header, then restart the app to apply it. The choice does not interrupt a stream.

FPS selection and diagnostics are hidden in normal use. See the [development guide](development.md) for developer tools.

## Troubleshooting

- If macOS asks for access to `local.macbridge.receiver-trust.v1` or `local.macbridge.sender-identity.v1`, these are MacBridge's own saved pairing records. An older development build may have created them under a different signing identity. For the installed MacBridge copy, **Always Allow** grants access to that item on later connections; **Allow** is temporary. Enter the login keychain password only in the macOS dialog. It can differ from the current Mac login password if the passwords have fallen out of sync. Do not reset the whole keychain or allow all applications access. If access fails, MacBridge shows the error instead of treating the computer as unpaired.
- If no device appears, check that the receiver is ready and both computers are on the same LAN. Check macOS local network permission and Windows network access.
- After changing network / IP, use **Stop → Refresh network → Ready to connect** on Windows.
- If video freezes or disconnects, prepare the receiver again and reconnect from the Mac. Forgetting identities or resetting permissions is not the first recovery step.
- When reporting a problem, include what you were doing, Wi-Fi / Ethernet and the error text from both devices. Do not share passwords, private keys or personal screenshots.

[Mac installation](macos-installation.md), [performance and limits](performance.md).
