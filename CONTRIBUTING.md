# Contributing to QuickJump

Report the macOS version, chip architecture, steps to reproduce and expected behavior. Use `demo` and `example.invalid` for examples. Remove private URLs, identifiers, clipboard contents and personal preferences from issues, commits and screenshots.

## Development

1. Branch from `main`. Keep each pull request focused on one change.
2. Keep English and Simplified Chinese strings in sync in `Sources/Resources/`.
3. Run `swift build` and `bash build.sh` on macOS. Check creating and editing a shortcut, previewing an encoded value, pasting, and reopening the panel after dismissing it.
4. Describe what you verified. Do not commit binaries, archives or local settings.

## Releases (maintainers)

Use `MAJOR.MINOR.PATCH` for breaking changes, compatible features and fixes, respectively. Keep `CFBundleShortVersionString` in `Info.plist` as the release version and increment the integer `CFBundleVersion` on each release. Add a `## X.Y.Z - YYYY-MM-DD` section at the top of `CHANGELOG.md` with public release notes.

After the changes reach `main` and the build passes, start from a clean, up-to-date checkout:

```sh
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
git tag -a "v$version" -m "QuickJump $version"
git push origin "refs/tags/v$version"
```

The tag workflow checks the version and release notes, builds the universal app on macOS, and publishes a GitHub Release with the DMG, ZIP and `SHA256SUMS`. Download all three assets into one folder and run `shasum -a 256 -c SHA256SUMS` to verify them. Never replace a published tag or its binaries; release a new patch instead.
