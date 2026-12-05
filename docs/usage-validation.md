# Mac usage scenarios — November 6, 2026

Basic step-4 checks, before Windows / network implementation. No long performance run or new runtime logic was added because these checks exposed no production defect.

Three tests joined the serialized VirtualDisplayLifecycleTests group to avoid parallel mutation of global display state. Real display tests require `MACBRIDGE_DISPLAY_TEST=1`:

- Public CGConfigureDisplayOrigin moved our virtual display above the main display. The actual location changed while the 1080p extended session stayed open; cleanup removed it.
- Changing our display to 1280 × 720 triggered session removal. Recreating it with the same DisplaySession restored 1920 × 1080 without mirroring and cleared the old error.
- Public CGConfigureDisplayMirrorOfDisplay mirrored the main display; the handler removed it. Recreating the same session restored extended 1080p.

Configurations were `.forAppOnly`, with no saved layout. Physical display IDs were not configuration targets; the existing main display was the mirror master. These tests called the DisplaySession handler without media capture. They do not replace manual System Settings changes during capture. An earlier real capture / mode-change run is in [stability validation](stability-validation.md).

## Other-app window

CUA opened TextEdit and created an empty Untitled document from its Open window. No user file or text was opened / written. After creating the virtual display, TextEdit's **Move to MacBridge** changed to **Move to Built-in Retina Display**, and a screenshot confirmed movement.

Removing the display returned the window to the physical screen, still accessible; display-movement menu entries disappeared. Command-W closed the empty test window without saving. macOS performed placement; no window-monitoring or forced-repositioning service was added. One TextEdit window does not guarantee recovery for every app, full-screen / Spaces, tabs or crashes.

## References and validation

Official DocC / Markdown read November 6, 2026:

- [CGConfigureDisplayOrigin](https://developer.apple.com/documentation/coregraphics/cgconfiguredisplayorigin(_:_:_:_:)): main origin is (0, 0); requested positions can be adjusted to avoid gaps / overlap. The test observed actual placement.
- [CGConfigureDisplayMirrorOfDisplay](https://developer.apple.com/documentation/coregraphics/cgconfiguredisplaymirrorofdisplay(_:_:_:)): joins a mirror set; a null master disables mirroring. The test checked the real mirror state.

An initial URL returned 404; official search / parent-symbol lookup resolved the pages. Target remains macOS 14; local macOS 27.2 / Xcode 27.2 / Swift 6.4.2. No new version support or release-channel claim follows.

`MACBRIDGE_DISPLAY_TEST=1 MACBRIDGE_MEDIA_TEST=1 swift test --package-path macOS --configuration release`: 20 tests, 6 suites, zero failures, 59.624 seconds, including 20 display cycles. A separate public display-list process found the original physical display only: ID 1, 1470 × 956, (0, 0), main=true, mirror=0. Concurrent hardware encoding counts are functional checks, not performance measurements.

Manual active-capture placement / mirroring, other apps / full-screen / multiple windows, sleep / permission withdrawal, sustained measurements and allocation / energy checks remained open.
