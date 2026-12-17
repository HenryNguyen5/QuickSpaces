# QuickSpaces

Press **Control + Left Arrow** or **Control + Right Arrow** to move one Space with a fast Dock swipe. To quit, use the overlapping rectangles in the menu bar.

## Set up

1. Run `make` on macOS 14 or later with Xcode Command Line Tools. Move `build/QuickSpaces.app` to Applications.
2. Open System Settings → Keyboard → Keyboard Shortcuts → Mission Control. Expand Mission Control and turn off **Move left a space** and **Move right a space**.
3. Open QuickSpaces. Allow it under System Settings → Privacy & Security → Accessibility so it can send swipes. Reopen QuickSpaces after granting access.

To restore the standard shortcuts, quit QuickSpaces and turn both Mission Control shortcuts back on.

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
