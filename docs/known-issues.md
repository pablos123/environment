# Known issues

Noctalia 5.8.0, SwayFX 0.5.1.

## Notifications

- Chrome puts the website address in the text.
- Critical notifications always have a red border.

## Lock screen

- The cursor is not centered while the password box is empty.
- The "Password" text can't be changed.
- No unlock animation after the screen turns off.
- A monitor with a new name can make Noctalia ignore `lockscreen.toml`. Fix: remove `[lockscreen_widgets]` and its subsections from `~/.local/state/noctalia/settings.toml`.

## Bar and menus

- The bar can't be shown only on the main monitor.
- The `Mod+N` menu doesn't close with Escape unless it's attached to the bar.
- The night light button only toggles the schedule. Right-click forces night colors.
- Volume and brightness don't snap to multiples of 5.

## Installation

- SwayFX has no Debian package, so it's built from source.
