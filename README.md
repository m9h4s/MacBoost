<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.png">
  <img src="docs/banner-light.png" alt="MacBoost" width="100%">
</picture>

<img src="https://img.shields.io/badge/macOS-14%2B-007AFF?style=flat-square&logo=apple&logoColor=white" alt="macOS 14 or later">
<img src="https://img.shields.io/badge/Swift-SwiftUI-7958D6?style=flat-square&logo=swift&logoColor=white" alt="Built with SwiftUI">
<img src="https://img.shields.io/badge/Apple%20Silicon%20%2B%20Intel-219B9B?style=flat-square" alt="Apple Silicon and Intel">
<a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-218060?style=flat-square" alt="MIT license"></a>

**[Download](../../releases/latest)** &nbsp;·&nbsp; [What it cleans](#what-it-cleans) &nbsp;·&nbsp; [Safety](#safety) &nbsp;·&nbsp; [Build](#build-from-source) &nbsp;·&nbsp; [فارسی](README.fa.md)
<!-- SCREENSHOTS: remove this line and the matching end line once docs/screenshots has the images
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/screenshots/cleaner-dark.png">
  <img src="docs/screenshots/cleaner-light.png" alt="The Cleaner screen: caches grouped by type, each with a checkbox and its size" width="900">
</picture>
END SCREENSHOTS -->
</div>

MacBoost lists the caches on your Mac, shows how much space each one takes, and tells you
how much free space you will have before you delete anything. It is free, open source, and
works entirely offline.

## Features

- **Tick to choose.** Every cache and every group has a checkbox. The space to be freed changes with each tick.
- **Live sizes.** Sizes appear while the scan runs, and refresh every minute while the Cleaner is open.
- **Sensible suggestions.** *Recommended* ticks only caches that rebuild themselves and belong to apps you are not using right now.
- **Honest results.** Every item is measured before and after. A file that could not be removed is never counted as freed.
- **Menu bar panel.** Live numbers, refresh, and quick cleaning of app or system caches.
- **Large files.** Finds big files in the folders you choose and moves the ticked ones to the Trash.
- **System overview.** CPU, memory pressure, swap, storage, network, battery health, and the apps using the most memory.
- **Yours to adjust.** Light, dark or system appearance. English, or Persian with a full right-to-left layout.
<!-- SCREENSHOTS: remove this line and the matching end line once docs/screenshots has the images
## Screenshots

<table>
  <tr>
    <td align="center" width="50%"><img src="docs/screenshots/menu-bar.png" alt="Menu bar panel with live gauges and quick cleaning" width="340"><br><sub>Quick clean from the menu bar</sub></td>
    <td align="center" width="50%"><img src="docs/screenshots/system.png" alt="System screen"><br><sub>System overview</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/large-files.png" alt="Large files screen"><br><sub>Large files</sub></td>
    <td align="center"><img src="docs/screenshots/persian.png" alt="The Cleaner in Persian, laid out right to left"><br><sub>Persian, right to left</sub></td>
  </tr>
</table>
END SCREENSHOTS -->
## Install

1. Download `MacBoost.dmg` from the [latest release](../../releases/latest) and drag MacBoost to Applications.
2. Open it. MacBoost is not notarized by Apple, so macOS blocks the first launch. Go to **System Settings → Privacy & Security** and choose **Open Anyway**.
3. Optional: turn on **Full Disk Access** for MacBoost in the same place. Without it, Safari, sandboxed apps and the Trash stay hidden.

Requires macOS 14 or later.

## What it cleans

| Group | Examples | Ticked by default |
|---|---|---|
| Applications | `~/Library/Caches`, Slack, Discord and other Electron apps | Yes, except Apple's own caches |
| Browsers | Safari, Chrome, Firefox, Edge, Brave, Arc, Opera, Vivaldi | Yes, if closed |
| Developer tools | Xcode DerivedData, Homebrew, npm, Yarn, pip, Composer, CocoaPods, VS Code | Yes, except slow ones to rebuild |
| Sandboxed apps | `~/Library/Containers/*/Data/Library/Caches` | Yes, except Apple's apps |
| Logs | `~/Library/Logs` | Yes |
| System-wide | `/Library/Caches`, `/Library/Logs` (asks for your password) | No |
| Trash | `~/.Trash` | No |


## Safety

Passwords, cookies, browsing history, documents and Xcode archives are never touched.

- **Allow-list only.** Every path is checked by [SafetyGuard.swift](mhsMacBoost/Engine/SafetyGuard.swift) right before deletion. Anything not on the list is refused.
- **No surprises from links.** Symbolic links are never followed.
- **Your password stays with macOS.** System-wide caches use the standard macOS password prompt.
- **Nothing leaves your Mac.** No network requests, analytics or accounts.
- **Tested.** The cleaning engine is [checked](Tests/EngineTests/main.swift) against a throw-away home folder on every push.

> [!NOTE]
> Caches are deleted permanently. Moving them to the Trash would not free any space.
> Some apps start more slowly the first time after their cache is cleaned.

## Build from source

Open `mhsMacBoost.xcodeproj` in Xcode 16 or later and press **⌘R**, or use Terminal:

```bash
bash scripts/test.sh        # checks the cleaning engine in a temporary folder
bash scripts/check.sh       # tests, builds and opens the app
bash scripts/build_dmg.sh   # creates dist/MacBoost.dmg
```

macOS may ask for Full Disk Access again after a new build.

<details>
<summary>Project layout</summary>

```
mhsMacBoost/
  App/        entry point
  Core/       localization, formatting, running commands
  Engine/     finding, measuring and deleting (no UI code)
  Stores/     state behind each screen
  UI/         theme, components, screens
  Resources/  bundled fonts
Tests/        checks for the engine
```

</details>

## Contributing

Bug reports and pull requests are welcome. To add a cache location, put it in
[CacheCatalog.swift](mhsMacBoost/Engine/CacheCatalog.swift), allow it in
[SafetyGuard.swift](mhsMacBoost/Engine/SafetyGuard.swift), and add a check to
[the tests](Tests/EngineTests/main.swift).

## License

Code is under the [MIT License](LICENSE). The bundled fonts, Poppins and Estedad, are under the
SIL Open Font License 1.1 ([texts](mhsMacBoost/Resources/Fonts)).

<div align="center"><br>Made by <a href="https://mhsoleymani.ir">Mohammad Hossein Soleymani</a></div>
