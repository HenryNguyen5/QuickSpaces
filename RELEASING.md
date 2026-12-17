# Releasing QuickSpaces

Run `make test` in a Mac desktop session. Run `SIGN_IDENTITY=- scripts/package.sh` to check the universal ZIP and DMG locally. These test builds use ad hoc signing.

## Release credentials

Create a [Developer ID Application certificate](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/) and export it with its private key from Keychain Access as a password-protected P12 file. Keep the file outside the repository.

In GitHub Settings → Environments, create a protected environment called `release`. Restrict deployment to release tags and add these environment secrets.

| Secret | Value |
|---|---|
| `DEVELOPER_ID_P12` | Base64 of the P12 file, produced by `base64 -i signing.p12` |
| `P12_PASSWORD` | P12 export password |
| `APPLE_ID` | Apple Account email for notarization |
| `TEAM_ID` | Apple Developer team ID |
| `APP_PASSWORD` | [App-specific password](https://support.apple.com/en-us/102654) for notarization |
| `TAP_TOKEN` | Fine-grained GitHub token with Contents read and write access to HenryNguyen5/homebrew-tap |

## Publish

Update the version in Info.plist and flake.nix. Increment CFBundleVersion. Push the tested commit to main, then tag that commit with the version from Info.plist.

```sh
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
git tag "v$version"
git push origin "v$version"
```

The workflow tests the app, builds both Mac architectures and submits the app and DMG for [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution). It publishes the DMG and ZIP to GitHub Releases. The Nix default package and Homebrew cask use the same ZIP and SHA-256 digest.

After publication, verify `nix build github:HenryNguyen5/QuickSpaces` and `brew install --cask henrynguyen5/tap/quickspaces` on separate clean installations. The Homebrew source formula tracks a separate commit. Update its URL, version and SHA-256 when changing that build.
