# Sway + Noctalia trial

Status: approved 2026-12-28

## Intent

Modernize the desktop: a consistent, good-looking setup that is also simple to
maintain. Nothing in the i3/X11 setup is broken, so the trial must earn the
switch. i3 stays the default and stays usable throughout.

## Approaches

| Approach | Tradeoff |
|---|---|
| **Sway + Noctalia (chosen)** | Closest to i3, one shell for nearly everything around the windows. No blur, shadows or rounded windows. Noctalia is a third-party repo. |
| Hyprland + Noctalia | Animations and blur, single-window screen sharing. Faster-moving compositor. |
| Sway + separate tools (Waybar, SwayNC, fuzzel...) | All from Debian, most control. Five tools to keep visually consistent. |

Chosen because the user likes the combination and rarely shares single windows.

## Scope

**In:** Sway session on tty2, Noctalia shell, existing keybindings, Vague
colors, home/work monitors, app-to-workspace rules.

**Out:** changing any tracked file, porting `bin/` scripts, removing X
packages, Noctalia rewriting other apps' themes.

## Design

### Files

Real files in `$HOME`, not in the repo. This keeps `reload-environment` and
stow out of the trial, and makes undoing it trivial.

- `~/.config/sway/config`
- `~/.config/noctalia/config.toml`
- `~/.config/noctalia/palettes/Vague.json`
- `~/.config/xdg-desktop-portal/sway-portals.conf`, rewritten by `start-sway`
  on each launch because that folder is a stow symlink
- `~/.local/bin/start-sway`

### Packages

- Debian: `sway`, `xwayland`, `xdg-desktop-portal-wlr`, `wl-clipboard`
- Noctalia's apt repo (`pkg.noctalia.dev`): `noctalia` and its keyring package.
  Its packages have the same listed maintainer as Debian's own noctalia package.
  That one is only in unstable (5.8.0-1) and needs newer libraries than Debian
  13 has. When upgrading to Debian 14, switch to Debian's package if it has
  arrived there and drop this repo.

### Session

`start-sway` is run by hand from tty2 after leaving i3. It stops
`x-session.target` (so dunst, picom and the applets don't compete with
Noctalia), clears the stale X variables from the user systemd environment,
sets the desktop variables to `sway`, and runs Sway. While it runs, a
runtime drop-in makes `x-session.target` refuse to start outside X11, because
D-Bus could otherwise start dunst on demand. It is removed on exit. Sway's config exports `WAYLAND_DISPLAY` to systemd and D-Bus.

i3 and Sway are not run at the same time: both share one D-Bus session, so
notifications would conflict and Chrome could open in the wrong session.

### Sway

- Keyboard: `eu` layout, repeat delay 230 ms, rate 50. keyd is untouched.
- Keybindings, gaps, 2px borders and border colors copied from i3.
- `$mod+Return` runs `open-terminal` directly, so a terminal is always
  reachable if Noctalia dies.
- Remapped to Noctalia: `$mod+o` launcher, `$mod+p` region screenshot,
  `XF86Sleep` lock, volume and brightness keys (including `$mod+F5/F6`).
  The docs' suggested `$mod+s` and `$mod+space` are not used: both are taken.
- New: `$mod+Shift+e` session menu, `$mod+n` control center.
- Outputs matched by monitor name (LG, Philips, Samsung TV), so one config
  covers both laptops. External on the left, `eDP-1` on its right at x=3840.
  Lid closed disables `eDP-1`.
- Workspaces 1-9 prefer the LG or Philips, then `eDP-1`, then any HDMI output.
  Workspace 0 prefers the TV, then `eDP-1`, then any HDMI output.
- Window rules match both `app_id` (native Wayland) and `class`/`instance`
  (XWayland). Actual ids are confirmed in the live session.

### Noctalia

- One floating bottom bar: workspaces on the left, clock in the center;
  tray, network, bluetooth, volume, battery, notifications and control center
  on the right.
- Fixed `Vague` palette built from the current polybar/i3 colors.
- Wallpapers from `~/images/wallpapers-current`, a per-machine symlink to one of
  the folders in `~/images/wallpapers`. Random rotation.
- App theme templates off: kitty, GTK and Neovim keep their current themes.
- No automatic idle lock or screen blanking, matching today's behavior.

### SwayFX (second step, after plain Sway works)

- `start-sway --fx` runs SwayFX; without the flag it runs Debian's Sway.
- SwayFX 0.5.1 with SceneFX 0.3, the newest pair that accepts Debian 13's
  wlroots 0.18. Built from source into `~/.local/opt/swayfx`, sources in
  `~/.base_repos/swayfx`. No automatic updates.
- `~/.config/sway/config-fx` includes the main config and adds 8px corners, soft
  shadows, light blur on Noctalia's surfaces, no dimming.

## Known gaps during the trial

- Screen sharing is whole-monitor only.
- `calendar-applet`, `sound-config`, `qr-scanner`, `dim-screen`,
  `lock-screen`, `quiet-mode`, `clean-urgent` and the `$mod+m` middle click are
  X11- or dunst-specific and not ported.
- Webapp launchers may open duplicates.
- Do not run `reload-environment` inside Sway: it restarts dunst and picom.

## Checks

1. `sway --validate` and `noctalia config validate` pass.
2. In the session: keybindings, `eu` layout, launcher, notifications,
   screenshot, copy/paste between kitty and Chrome, lock **and unlock**.
3. Dock, undock, lid close and open; workspaces land correctly.
4. Whole-monitor screen sharing in Chrome.
5. Leaving Sway and running `startx` gives an unchanged i3.

## Decision after some normal days of use

- **Keep:** a second design moves the configs into the repo, ports or deletes
  the scripts, and removes the X parts.
- **Drop:** delete the files above, the packages and the apt source.

## Left to the builder

Exact bar spacing, palette role mapping, wallpaper interval.
