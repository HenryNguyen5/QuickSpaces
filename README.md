# QuickSpaces

Press **Control + Left Arrow** or **Control + Right Arrow** to switch Spaces on macOS 14 or later.

## Install

Choose one method. Source builds use a local signature, so macOS may ask for Accessibility access again after an update.

### Nix

```sh
nix build github:HenryNguyen5/QuickSpaces
open result/Applications/QuickSpaces.app
```

For nix-darwin, add `inputs.quickspaces.url = "github:HenryNguyen5/QuickSpaces";` to your flake. In a module with access to `inputs`, add the package to your system packages.

```nix
environment.systemPackages = [
  inputs.quickspaces.packages.${pkgs.system}.default
];
```

The default package builds from source until a notarized release is available. Use `#source` to keep building locally.

### Homebrew

Install Xcode Command Line Tools, then use the [QuickSpaces tap](https://github.com/HenryNguyen5/homebrew-tap).

```sh
brew install --formula henrynguyen5/tap/quickspaces
open "$(brew --prefix henrynguyen5/tap/quickspaces)/QuickSpaces.app"
```

### Local build

Run `make` with Xcode Command Line Tools installed. Move `build/QuickSpaces.app` to Applications and open it.

## Set up

1. In System Settings → Keyboard → Keyboard Shortcuts → Mission Control, turn off **Move left a space** and **Move right a space**.
2. Allow QuickSpaces under Privacy & Security → Accessibility. If the menu bar shows a pause icon, click it and choose **Enable QuickSpaces**.
3. Choose **Launch at Login** in the menu bar to start QuickSpaces when you sign in.

Uncheck **Enable QuickSpaces** to release both shortcuts. QuickSpaces remembers this choice across launches. To restore the standard shortcuts, turn both Mission Control shortcuts back on.

## Accessibility after rebuilding

The build uses the first valid Apple Development identity in your keychain. To choose a different certificate, run `make -B SIGN_IDENTITY="certificate name"`. Without a development certificate, the build uses an ad hoc signature that changes when the executable changes.

If Accessibility shows QuickSpaces as enabled but the app still requests access, quit QuickSpaces. Remove its entry with the minus button, then add the current app with the plus button and reopen it.

## Secure Keyboard Entry

QuickSpaces registers both shortcuts with macOS through Carbon’s `RegisterEventHotKey`. This avoids the keyboard event tap affected by [InstantSpaceSwitcher issue 109](https://github.com/jurplel/InstantSpaceSwitcher/issues/109).

Run `make test` from a Mac desktop session. The tests check swipe events and shortcut handling. They register Control + Option + Command + Shift + Arrow briefly during Secure Input so Mission Control can keep its default shortcuts during testing.

For a live check, create two desktops in Mission Control. Place an iTerm2 window on each desktop and enable **iTerm2 → Secure Keyboard Entry**. Press Control + Right Arrow from the first desktop, then Control + Left Arrow from the second. Each press should move one Space without the usual slide.

The swipe format uses undocumented macOS event fields. System updates can change it. Adapted from [InstantSpaceSwitcher](https://github.com/jurplel/InstantSpaceSwitcher/tree/2b883a995d1c81fbc6d75704372a6a0b546bb1ff) under the MIT license.

## References

[Apple](https://support.apple.com/guide/mac-help/mh14112/mac) describes Spaces and Mission Control shortcuts.

[iTerm2](https://iterm2.com/documentation-menu-items.html) calls its input protection Secure Keyboard Entry.

[KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts) documents Carbon registration for global keyboard shortcuts.

[Apple](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp) documents how macOS manages login items.

See [Releasing QuickSpaces](RELEASING.md) for signing and distribution.
