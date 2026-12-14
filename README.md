<p align="center"><img src="docs/icon.png" width="100" height="100" alt="QuickJump"></p>
<h1 align="center">QuickJump</h1>
<p align="center">Open a URL from any Mac app with a keyword and a value.</p>
<p align="center"><a href="../../releases/latest">Download for macOS</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="CHANGELOG.md">Changelog</a></p>

Press **⌥ Space**, type `demo 123`, and see the destination before you press **Return**. QuickJump replaces `{Query}` in a URL template and opens the result in your default browser.

```text
Shortcut    demo
Template    https://example.invalid/?q={Query}
Input       demo hello world
Result      https://example.invalid/?q=hello%20world
```

The built-in `demo` uses a deliberately non-working domain. **Edit it with ⌘E before opening it**, or create a new shortcut with **⌘N**. Use a site you trust.

## Install

Requires **macOS 13 or later**. The same download runs on Apple silicon and Intel Macs.

1. From **Releases → Latest**, get the universal `.dmg`. Open it and drag **QuickJump** to **Applications**. Alternatively, unzip the `.zip` and move the app there.
2. Launch QuickJump. Look for the square arrow **↗** in the menu bar, not the Dock. Click to toggle the panel, or right-click to quit.
3. To update, quit the previous version and replace the app. Saved shortcuts and preferences are stored separately.

The app is ad-hoc signed, **not** Developer ID signed or notarized. macOS may block the first launch. If you trust the build, use **System Settings → Privacy & Security → Open Anyway** after the first attempt, or build from source. Do not disable system security.

To check either download, place `SHA256SUMS` beside it and run `shasum -a 256 QuickJump-*.dmg` (or `.zip`). Compare the result with the matching line in `SHA256SUMS`.

## Use

| Action | Shortcut |
| --- | --- |
| Show or hide the panel | ⌥ Space, configurable with ⌘, |
| Select a shortcut | ↑ / ↓ |
| Complete its name | Tab or Return without a value |
| Open the previewed destination | Return with a value |
| Create / edit / save | ⌘N / ⌘E / ⌘S |
| Go back or hide | Esc |

- Names are case-insensitive and have no spaces. Values may include spaces and Unicode. `demo123` also works when it does not conflict with a shortcut name.
- Use an HTTP(S) URL with `{Query}` after the host. Every occurrence receives the same percent-encoded value. To delete a shortcut, open its editor.
- Clicking outside hides the panel. Pasting preserves the insertion point or selection. The clipboard picker's **⌘⇧C** is not taken over.
- Use the gear in the lower right to record another hotkey. To use **⌘ Space**, first free the shortcut in **Keyboard → Keyboard Shortcuts → Spotlight**.

## Privacy

QuickJump stores shortcuts and settings in local preferences. It has no analytics and saves no query history. Opening a link passes the entire resolved URL to your browser, which may keep its own history. Never put credentials in a template or value.

## Build

On macOS with Xcode or Command Line Tools (Swift 5.9+), run:

```sh
bash build.sh
open dist/QuickJump.app
```

The build compiles both architectures, verifies the app signature and produces a DMG, a ZIP and `SHA256SUMS` in `dist/`. No third-party packages are required. For a development build, run `swift build`.

[Contributing and releases](CONTRIBUTING.md) · [MIT license](LICENSE)
