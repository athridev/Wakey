<p align="center">
  <img src="Resources/AppIcon.png" width="144" alt="Wakey app icon">
</p>

<h1 align="center">Wakey</h1>

<p align="center">
  A tiny native macOS menu-bar switch for long builds, demos, and deep-work sessions.
</p>

<p align="center">
  <a href="https://github.com/athridev/Wakey/actions/workflows/build.yml"><img src="https://github.com/athridev/Wakey/actions/workflows/build.yml/badge.svg" alt="Build"></a>
  <img src="https://img.shields.io/badge/macOS-13%2B-111827?logo=apple" alt="macOS 13+">
  <img src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white" alt="Swift 6">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-22c55e" alt="MIT License"></a>
</p>

<p align="center">
  <img src="Media/Wakey-popover.png" width="360" alt="Wakey menu-bar popover in its active state">
</p>

Wakey keeps your Mac and display awake when a long-running task needs to finish.
One click turns it on; another returns macOS to its normal energy settings.

## Why Wakey

- **Native and tiny** — SwiftUI + AppKit, with no third-party runtime dependencies.
- **One-click control** — the menu bar always shows whether Wakey is active.
- **Timed sessions** — stay awake indefinitely, for 30 minutes, 1 hour, or 2 hours.
- **Launch at login** — optional and managed through Apple's `SMAppService`.
- **No fake input** — Wakey never moves the cursor or injects keyboard events.
- **Private by design** — no network calls, analytics, accounts, or personal-data access.

## How it works

Wakey creates two scoped IOKit power assertions while enabled:

| Assertion | Purpose |
| --- | --- |
| `PreventUserIdleSystemSleep` | Keeps the Mac awake during idle time |
| `PreventUserIdleDisplaySleep` | Keeps the display from dimming or sleeping |

Both assertions are released immediately when Wakey is turned off or quits. If
the process is terminated unexpectedly, macOS releases them automatically.

Wakey does **not** bypass closing the laptop lid, choosing Sleep manually,
shutting down, losing power, or administrator-enforced device policies.

## Build from source

Requirements:

- macOS 13 or newer
- Swift 6 / Xcode Command Line Tools

```bash
git clone https://github.com/athridev/Wakey.git
cd Wakey
./package.sh
open dist/Wakey.app
```

The packaging script compiles a release build, generates the complete `.icns`
icon set, creates a standard `.app` bundle, and applies a local ad-hoc signature.

## Project layout

```text
Sources/Wakey/
├── AppDelegate.swift      # status item, popover, and app lifecycle
├── WakeController.swift   # IOKit assertions, timer, login-item state
├── WakeyView.swift        # SwiftUI popover
└── main.swift             # explicit AppKit startup
```

## Security and privacy

Wakey requests no Accessibility, Screen Recording, camera, microphone, or
location permissions. It does not install a daemon, kernel extension, or
privileged helper. See [SECURITY.md](SECURITY.md) for the reporting policy.

## Contributing

Thoughtful fixes and focused improvements are welcome. Read
[CONTRIBUTING.md](CONTRIBUTING.md), open an issue, or send a pull request.

## License

[MIT](LICENSE) © 2026 Athari
