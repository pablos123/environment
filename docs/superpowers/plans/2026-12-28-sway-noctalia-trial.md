# Sway + Noctalia Trial Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Sway + Noctalia session started by hand from tty2, with i3 unchanged.

**Architecture:** Untracked files in `$HOME`. `start-sway` prepares the session and cleans up after it, Sway manages windows, Noctalia provides everything around them.

**Tech Stack:** Sway 1.10.1, Noctalia 5.8.0, bash, Debian 13.

**Spec:** `docs/superpowers/specs/2026-12-28-sway-noctalia-trial-design.md`

## Global Constraints

- No tracked file changes and no commits. The spec and this plan stay untracked.
- Executables use hyphens and `#!/usr/bin/env bash`, and follow `docs/bash-coding-standards.md`.
- Never run `reload-environment` during the trial session.
- Never start Sway while i3 is running.
- `sudo` needs a password: the user runs those commands in their own terminal.

## Review Focus

1. Noctalia crashes: `$mod+Return` still opens a terminal (Task 4).
2. Lock screen rejects the password: recoverable from another tty (Task 4).
3. `start-sway` run while i3 is up: refuses and changes nothing (Task 3).
4. Sway fails to start: the X services block is still removed (Task 3).
5. Laptop used undocked, or lid closed with no monitor: workspaces stay reachable after reopening (Task 4).

---

### Task 1: Packages

- [x] **Step 1: User installs the Debian packages**

```bash
sudo apt install --no-install-recommends sway xwayland xdg-desktop-portal-wlr wl-clipboard grim slurp
```

A simulation on 2026-12-28 (before `grim` was added, for the off-screen check) showed 10 new packages and no removals.

- [x] **Step 2: User adds Noctalia's repo and installs it**

```bash
cd "$(mktemp --directory)"
wget https://pkg.noctalia.dev/deb/nickh-archive-keyring.deb
sudo dpkg --install nickh-archive-keyring.deb
sudo wget --output-document=/etc/apt/sources.list.d/noctalia-trixie.sources https://pkg.noctalia.dev/deb/noctalia-trixie.sources
sudo apt update
sudo apt install --no-install-recommends noctalia
```

If apt proposes removing anything, stop and answer no.

- [x] **Step 3: Verify**

Run: `sway --version && dpkg-query --show noctalia && i3 --version`
Expected: Sway 1.10.1, Noctalia 5.8.0 or newer, i3 still installed.

### Task 2: Noctalia config and palette

**Files:**
- Create: `~/.config/noctalia/palettes/Vague.json`
- Create: `~/.config/noctalia/config.toml`

- [x] **Step 1: Write the palette** with `"version": 2` and these `dark` roles:

| Role | Value | Role | Value |
|---|---|---|---|
| `primary` | `#8aadf4` | `on_primary` | `#141415` |
| `secondary` | `#94c9b2` | `on_secondary` | `#141415` |
| `tertiary` | `#e6c384` | `on_tertiary` | `#141415` |
| `error` | `#e06c75` | `on_error` | `#141415` |
| `surface` | `#141415` | `on_surface` | `#c9c7cd` |
| `surface_container` | `#1c1f26` | `on_surface_variant` | `#6e6a86` |
| `hover` | `#2a2e36` | `on_hover` | `#c9c7cd` |
| `outline_variant` | `#2a2e36` | | |

Also add a complete `terminal` object, using the colors from kitty's `themes/Vague.conf`. Noctalia 5.8.0 rejects the palette without it, though its docs don't say so and `config validate` doesn't catch it.

- [x] **Step 2: Write the config**

```toml
[shell]
setup_wizard_enabled = false
telemetry_enabled = false
font_family = "GeistMono Nerd Font"

# One switch for every panel; the launcher has none of its own.
[shell.animation]
enabled = false

[shell.launcher]
layout = "simple"
categories = false
compact = true
show_icons = false
show_app_origin_indicator = false

# Commands from PATH, next to the applications. Login bash, because Noctalia
# runs these through "sh -lc", which resets PATH.
[shell.launcher.dmenu.entry.path]
label = "Commands"
command = "bash -lc list-path-commands"
exec = "bash -lc {selection}"
prefix = "run"
global = true

[theme]
source = "custom"
custom_palette = "Vague"

[theme.templates]
enable_builtin_templates = false

[bar]
order = ["default"]

[bar.default]
position = "bottom"
thickness = 30
margin_edge = 5
margin_ends = "2%"
concave_edge_corners = false
reserve_space = true
start = ["workspaces"]
center = ["clock"]
end = ["tray", "network", "bluetooth", "volume", "battery", "notifications", "control-center"]

[wallpaper]
enabled = true
directory = "/home/pab/images/wallpapers-current"
fill_mode = "crop"

[wallpaper.automation]
enabled = true
interval_seconds = 1800
order = "random"

[keybinds]
up = ["up", "ctrl+p"]
down = ["down", "ctrl+n"]
```

No idle section: those behaviors are off by default.

- [x] **Step 3: Verify**

Run: `jq '.dark | length' ~/.config/noctalia/palettes/Vague.json && noctalia config validate`
Expected: `15`, and no validation errors. Fix any rejected key using https://docs.noctalia.dev/noctalia/.

### Task 3: Sway config and launcher

**Files:**
- Create: `~/.config/sway/config`
- Create: `~/.config/xdg-desktop-portal-wlr/config` (monitor chooser: click a monitor with `slurp`)
- Create: `~/.local/bin/start-sway`

- [x] **Step 1: Write the Sway config**, starting from `dotfiles/config/.config/i3/config`.

Copy unchanged: font, `$mod`, focus/move/workspace/floating/fullscreen/sticky bindings, borders, and the `client.*` colors, inlined from `themes/rasmus_vague.conf`. Copy the gaps, but use `gaps bottom 5`: i3's 30 only made room for polybar.

Drop: `autorandr`, `clean-urgent`, `open-bar`, `$mod+m`.

Keep the delayed starts of `open-terminal` (3 s) and `open-browser` (6 s). Add:

```
input type:keyboard {
    xkb_layout eu
    repeat_delay 230
    repeat_rate 50
}

set $lg "LG Electronics LG FULL HD 0x01010101"
set $philips "Philips Consumer Electronics Company PHL 272V8 0x00008049"
set $tv "Samsung Electric Company SAMSUNG 0x01000E00"
output $lg mode 1920x1080 position 1920 0
output $philips mode 1920x1080 position 1920 0
output $tv mode 3840x2160@30Hz position 0 0
output eDP-1 mode 1920x1080 position 3840 0
bindswitch --reload --locked lid:on output eDP-1 disable
bindswitch --reload --locked lid:off output eDP-1 enable

exec dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP XDG_SESSION_DESKTOP XDG_SESSION_TYPE && noctalia
exec solaar -w hide
```

Workspaces 1-9: `workspace N output $lg $philips eDP-1 HDMI-A-1`. Workspace 0: `workspace 0 output $tv eDP-1 HDMI-A-1`. Workspace 0 must be listed first: a screen that appears gets the first free workspace listed for it.

Bindings, all through `noctalia msg`:

| Key | Command |
|---|---|
| `$mod+o` | `panel-toggle launcher` |
| `$mod+n` | `panel-toggle control-center` |
| `$mod+Shift+e` | `panel-toggle session` |
| `$mod+p` | `screenshot-region` |
| `XF86Sleep` | `session lock` |
| `XF86AudioRaiseVolume` / `LowerVolume` / `Mute` | `volume-up` / `volume-down` / `volume-mute` |
| `XF86MonBrightnessUp`, `$mod+F6` | `brightness-up all` |
| `XF86MonBrightnessDown`, `$mod+F5` | `brightness-down all` |

Window rules: keep every i3 rule for XWayland. After each, add an `app_id` version with the same action. For Chrome webapps, expect `^chrome-<host>__`; Task 4 confirms the real ids.

- [x] **Step 2: Validate**

Run: `sway --validate --config ~/.config/sway/config`
Expected: exit 0, no errors.

- [x] **Step 3: Write `start-sway`**, executable, sourcing `lib/helpers.bash`. In order:

1. Die if `DISPLAY` or `WAYLAND_DISPLAY` is set, or `pgrep --uid "${UID}" --exact i3` matches.
2. Stop `x-session.target` and the three `xdg-desktop-portal` services. Cleanup stops the portals again. They keep the session type they started with, so a stale one has no screen sharing.
3. Register cleanup through the helpers' `cleanup`/`on_exit` mechanism, as `bin/wallpaper-config` does. Cleanup removes the drop-in from step 4, reloads systemd, and unsets `WAYLAND_DISPLAY`, `SWAYSOCK` and `DISPLAY` in the systemd user environment.
4. Write `${XDG_RUNTIME_DIR}/systemd/user/x-session.target.d/sway-trial.conf` with `[Unit]` and `ConditionEnvironment=XDG_SESSION_TYPE=x11`, set `XDG_SESSION_TYPE=wayland` in the systemd user environment, and reload. (`mask --runtime` does not work: units in `~/.config` take priority over it.)
5. Unset `DISPLAY` and `XAUTHORITY` in the systemd user environment.
6. Write `~/.config/xdg-desktop-portal/sway-portals.conf`: `[preferred]`, `default=gtk`, and `wlr` for both `org.freedesktop.impl.portal.ScreenCast` and `org.freedesktop.impl.portal.Screenshot`.
7. Export `XDG_CURRENT_DESKTOP=sway`, `XDG_SESSION_DESKTOP=sway`, `XDG_SESSION_TYPE=wayland`, and the same `DBUS_SESSION_BUS_ADDRESS` as `.xinitrc`.
8. Run `sway` without `exec`, so cleanup runs. With `--fx`, run `~/.local/opt/swayfx/bin/sway --config ~/.config/sway/config-fx` instead; die if it is not built. Die on any other argument.

- [x] **Step 4: Test the script without starting Sway**

- `shellcheck -x ~/.local/bin/start-sway`: clean.
- From i3, run `start-sway`: refuses with a nonzero exit, and `systemctl --user is-active x-session.target dunst.service` still reports both active.
- In the scratchpad, with stub `systemctl` (logs its arguments), `pgrep` (exits 1) and `sway` (exits 1) first in `PATH`, a temporary `XDG_CONFIG_HOME`, and `DISPLAY` and `WAYLAND_DISPLAY` unset: the drop-in exists while `sway` runs and is gone afterwards. The script must honor `XDG_CONFIG_HOME` for this.

- [x] **Step 5: Off-screen check with the installed packages**

Run Sway headless with its own `XDG_RUNTIME_DIR` and `dbus-run-session`, start Noctalia in it, and take a `grim` screenshot. Expected: a bottom bar in Vague colors, and no palette warning or fatal error in Noctalia's log.

### Task 4: Live check (user, with fixes from the logs)

- [ ] **Step 1:** Save work, exit i3, log out of tty1. Log in on tty2 and run `start-sway 2> ~/sway-trial.log`.
- [ ] **Step 2:** Terminal, launcher, screenshot, control center and session menu open. `eu` characters type correctly. Copy/paste works between kitty and Chrome. `notify-send test` shows a Noctalia notification.
- [ ] **Step 3:** Run `pkill noctalia`, then press `$mod+Return`: a terminal opens. Restart it with `swaymsg exec noctalia`.
- [ ] **Step 4:** Log in on tty3 first. Lock and unlock with the password. If unlocking fails, run `pkill sway` on tty3, then check which PAM service Noctalia uses.
- [ ] **Step 5:** Open the usual apps and compare `swaymsg -t get_tree | jq -r '.. | .app_id? // empty' | sort -u` with the window rules. Fix mismatches, then `swaymsg reload`.
- [ ] **Step 6:** Undock, redock, close and open the lid, both docked and undocked. Every workspace stays reachable, and 0 is on the laptop screen when docked.
- [ ] **Step 7:** Share a whole monitor from Chrome.
- [ ] **Step 8:** Exit Sway, log out of tty2, log in on tty1. i3 starts with polybar, picom, dunst and wallpaper as before. `git -C ~/environment status --short` shows only `docs/superpowers/`.

### Task 5: SwayFX (after Task 4 passes)

**Files:**
- Create: `~/.config/sway/config-fx`
- Create: `~/.base_repos/swayfx` (0.5.1, with SceneFX 0.3 in `subprojects/scenefx`)
- Create: `~/.local/opt/swayfx`

- [ ] **Step 1:** User installs the build dependencies:

```bash
sudo apt install --no-install-recommends libwlroots-0.18-dev libjson-c-dev libpcre2-dev libcairo2-dev libpango1.0-dev libevdev-dev libinput-dev libxcb-icccm4-dev libxcb1-dev wayland-protocols libwayland-dev libgdk-pixbuf-2.0-dev libgles-dev libegl-dev libgbm-dev libdrm-dev libpixman-1-dev libxkbcommon-dev libsystemd-dev libudev-dev
```

- [ ] **Step 2:** Build with meson, prefix `~/.local/opt/swayfx`, SceneFX linked statically. `~/.local/opt/swayfx/bin/sway --version` reports SwayFX 0.5.1.
- [ ] **Step 3:** Write `config-fx`: include the main config, `corner_radius 8`, shadows on with blur radius 20 and `#0000007F`, blur on with 2 passes and radius 4, plus `layer_effects` for the Noctalia namespaces found in the live session. Validate it with the SwayFX binary.
- [ ] **Step 4:** User runs `start-sway --fx` from tty2 and repeats Task 4 steps 2-6. Plain `start-sway` still works.

## Undo

```bash
rm --recursive ~/.config/sway ~/.config/xdg-desktop-portal-wlr ~/.config/noctalia ~/.local/state/noctalia
rm --recursive --force ~/.local/opt/swayfx ~/.base_repos/swayfx
rm ~/.local/bin/list-path-commands ~/.local/bin/start-sway ~/.config/xdg-desktop-portal/sway-portals.conf ~/sway-trial.log
sudo apt purge noctalia sway xwayland xdg-desktop-portal-wlr wl-clipboard grim slurp nickh-archive-keyring
sudo rm /etc/apt/sources.list.d/noctalia-trixie.sources
```

Read apt's removal list before confirming.
