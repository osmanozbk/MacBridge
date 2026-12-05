# Virtual-display validation — November 6, 2026

## Implementation

The Mac menu creates / removes a virtual display and opens display settings. Its mode is 1920 × 1080, 1×, 60 Hz; this does not establish 60 FPS streaming. Public CoreGraphics configuration places it to the right of the main display as an extended desktop without intentionally changing the physical resolution. macOS can briefly select mirroring during creation, causing rearrangement.

Private classes and ABI signatures are checked before use. Failures appear in menu status. ARC holds the display for the session and releases it on removal. The main layout is not saved persistently. Quit cleanup was implemented before its visual check.

## Real test

Local arm64 macOS 27.2 graphical session, Xcode 27.2 / Swift 6.4.2, Release. Twenty create / remove cycles checked 1080p dimensions, no mirroring, exactly one added display, idempotent start / removal and restoration of the original online display set. A separate local process distinguished CoreGraphics' stale same-process list from actual system state.

Synchronization uses bounded empty public configuration transactions at create / remove transitions, without persistent scanning. Releasing the object alone did not reliably refresh local state on this OS. Immediate cancellation and normal start / stop also passed. Three Swift Testing tests completed in about 33 seconds, including the 20 cycles.

Initial UI automation timed out twice. At that point menu appearance, VoiceOver, light / dark, System Settings, window movement / recovery, sleep and crashes had not been visually verified. These cycles did not establish leak freedom or low energy use: CPU, physical memory, WindowServer and battery comparisons were absent. Other macOS versions were not tested; network transport did not exist yet. See [capture validation](capture-validation.md) for the subsequent stage.

## Manual procedure used at this stage

1. Open the app and choose **Create virtual display**.
2. Open display settings; verify the MacBridge display is an extended desktop and adjust placement if needed.
3. Move an empty test window right. No Windows receiver existed at this stage.
4. Remove the virtual display and check that the window returns to a visible display.
5. Create it again, quit from the menu and check removal.

Use an empty window rather than unsaved important work during initial placement checks.

## Later update on the same day

After adding the control window, UI automation worked. System Settings showed MacBridge → Use as: Extended display, 1920 × 1080 (Default). Removal left only Built-in Display. A normal 30-second test, persistent result, Cmd+Q and relaunch were checked. Relaunch had no virtual display and screen-recording permission was ready. The earlier visual-check limitation describes the initial attempts. Other-app windows, crashes, sleep / lock and long memory checks remained open.
