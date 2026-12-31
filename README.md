<p align="center">
  <img src="Resources/AppIcon.png" width="112" alt="">
</p>
<h1 align="center">TapDeck</h1>
<p align="center">
  <strong>Middle-click with three fingers on your Mac.</strong><br>
  Map trackpad taps and clicks to mouse buttons, workspace controls, or your favorite apps.
</p>
<p align="center">
  <a href="https://github.com/peterlee0127/MacOS-clicker/releases/latest"><strong>Download for macOS</strong></a> ·
  <a href="https://tapdeck.peterlee.app/">Website</a> ·
  <a href="#build-and-run">Build from source</a> ·
  <a href="Documentation/README.zh-Hant.md">繁體中文</a>
</p>
<p align="center">
  <a href="https://github.com/peterlee0127/MacOS-clicker/actions/workflows/build.yml"><img src="https://github.com/peterlee0127/MacOS-clicker/actions/workflows/build.yml/badge.svg?branch=main" alt="Build and tests"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-333333?logo=apple" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
</p>

<p align="center">
  <img src="Documentation/Screenshots/gesture-settings.png" width="620" alt="TapDeck Gestures with three-finger taps and clicks set to Middle Click">
</p>

## Get started

1. Download the DMG from [GitHub Releases](https://github.com/peterlee0127/MacOS-clicker/releases), drag **TapDeck** into **Applications**, and open it.
2. Choose **Open System Settings** and enable TapDeck in **Privacy & Security → Accessibility**. This lets TapDeck monitor clicks and send mouse and keyboard events.
3. Open **Test** and tap with three fingers. Watch the contact points and the counter next to **Three-finger Tap**. TapDeck won’t run any assigned actions while this page is open.
4. Close Settings. In your browser, tap a link with three fingers to open it in a new tab.

TapDeck runs in the background on **macOS 14 Sonoma or later** with a built-in Mac trackpad or Apple Magic Trackpad. Physical clicks need pressure support. One-finger Force Click requires Force Touch.

## Make it yours

In **Gestures**, choose an action to enable a gesture. Switch it off to keep the assignment for later. Changes take effect immediately.

| Fingers | Tap | Physical click |
| --- | --- | --- |
| One | — | Force Click → Quick Look |
| Two | Off | Off |
| Three | Middle Click | Middle Click |
| Four | Mission Control | Off |

Two-finger gestures start off to leave macOS secondary click available. Assign **Left Click**, **Middle Click**, **Right Click**, **Quick Look**, **Mission Control**, **App Exposé**, or **Show Desktop**. Choose **Open or Switch to App** to launch an app or bring its windows forward.

- **Missing quick taps?** Increase Maximum Tap Duration or Movement Tolerance. **Reset Sensitivity** restores 360 ms and 4.5% without changing your actions.
- **Want to pause?** Use the menu bar icon. In **General**, you can also set haptic feedback, launch at login, or hide the icon.
- **Lost the icon?** Reopen TapDeck from Spotlight or Finder. While TapDeck is active, press <kbd>⌘</kbd> <kbd>,</kbd> for Settings or <kbd>⌘</kbd> <kbd>Q</kbd> to quit.

<p align="center">
  <img src="Documentation/Screenshots/gesture-test.png" width="48%" alt="Live finger positions and counts for each recognized gesture">
  <img src="Documentation/Screenshots/activity-log.png" width="48%" alt="Diagnostics with searchable gesture and monitoring events">
  <br><sub>Test and Diagnostics in a development build with sample input. Released versions may look different.</sub>
</p>

## Troubleshooting

| Symptom | What to try |
| --- | --- |
| A three-finger tap also opens Look Up | Under **System Settings → Trackpad**, turn off **Look up & data detectors** or change its gesture. |
| Gestures stop after wake | Check the trackpad connection and choose **Reconnect**. TapDeck also retries automatically. |
| A gesture appears in Test but does nothing elsewhere | Leave Test, check **Enable Recognition** in [General](Documentation/Screenshots/general-settings.png), and check the gesture’s switch and action. |
| Accessibility access is still missing | Check the app you authorized. If needed, use **Diagnostics → Permissions and Maintenance → Reset Accessibility Permission**, then grant access again. |

**Diagnostics** can record up to 1,000 recent events in memory. Search by category or message, then use **Copy Matches** to export the results. Disabling logging keeps existing entries until you clear the log or quit. An action request only confirms that TapDeck issued the command.

## Privacy and compatibility

Touch processing stays on your Mac. Logging is off by default. TapDeck has no networking, analytics, or cloud dependency. The interface follows your macOS language preference for English or Traditional Chinese.

TapDeck loads Apple’s private `MultitouchSupport.framework` at runtime for global trackpad input. It uses Core Graphics for mouse and keyboard events. The app is distributed directly through GitHub, and macOS updates can affect recognition.

## Build and run

Open `TapDeck.xcodeproj` in Xcode, choose **TapDeck (Direct)**, select your signing team, and run with ⌘R. Once signing is configured, you can also build and run from Terminal.

```sh
xcodebuild -project TapDeck.xcodeproj -scheme 'TapDeck (Direct)' \
  -configuration Debug -destination 'platform=macOS' -derivedDataPath DerivedData build
open 'DerivedData/Build/Products/Debug/TapDeck Dev.app'
```

Debug builds use `app.peterlee.tapdeck.debug` and keep their preferences and Accessibility permission separate from the release app, `app.peterlee.tapdeck`. Launch at Login is disabled in debug builds.

For command-line development with Swift 6, run the same checks as CI.

```sh
swift build -c release
swift test
```

See the [string catalog](Resources/Localizable.xcstrings) for both languages, the [website guide](website/README.md) for local previews, and the [release guide](RELEASING.md) for signing and notarization.
