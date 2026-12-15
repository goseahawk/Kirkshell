# Kirkshell

A desktop for Arch Linux built on Hyprland (0.57, Lua config) and Quickshell
(0.3), in the style of the Kirkus theme (https://github.com/goseahawk/kirkus).
It uses KDE apps (Dolphin, Konsole, Kate) but does not need Plasma. Plasma was
the starting point; Kirkshell is meant to grow away from it, so don't describe
it as a Plasma copy.

The owner's computer is a 2015 MacBook Air used with the lid closed, external
monitors, a USB keyboard and a USB-C Apple trackpad. Keep that setup working.

## Layout

- `install.sh`: the installer, run with `curl ... | bash`. It clones this repo
  to `~/.local/share/kirkshell`, installs official Arch packages, links every
  file in `systemd/` into `~/.config/systemd/user`, builds the title bar and
  tray parts, and checks the config. `kirkshell update` and `uninstall` use it.
- `bin/kirkshell`: the command line tool (`update`, `check`, `restart`,
  `reload`, `settings`, `titlebars build`, `tray build|status`, ...).
- `bin/kirkshell-start`, `bin/kirkshell-session-start`, `share/kirkshell-session`:
  session start-up. `systemd/kirkshell-session.target` pulls in the services.
- `hypr/hyprland.lua` and `hypr/kirkshell/*.lua`: the Hyprland config (binds,
  input/touchpads, displays and the lid, window rules, look, title bars).
  `share/hyprland-user.lua` is the template for the user's own file.
- `quickshell/`: the shell. `shell.qml` is the root; `services/` are
  singletons (Tasks, Apps, Session, Displays, ...); `panel/`, `settings/`
  (the Kirkshell Settings app), `lock/`, `logout/`, `switcher/`, `desktop/`,
  `notifications/`, `osd/`, `popups/`, `auth/` (admin password prompt).
- `plugins/minimize/`: a Hyprland plugin, built on the user's machine by
  `bin/kirkshell-titlebars` for their Hyprland version.
- `tray/xembed-tray.c`: bridges old X11 (XEmbed) tray icons to the panel's
  StatusNotifierItem tray. Built on the user's machine by
  `bin/kirkshell-xembed-tray` (rebuilt when the source changes) and run by
  `systemd/kirkshell-xembed-tray.service`.
- `share/kirkshell-keyboard-wake`: system-sleep hook letting USB keyboards
  wake the Mac with the lid closed.

## Rules

- Every user-facing setting goes in Kirkshell Settings (`quickshell/settings/`),
  stored in `~/.config/kirkshell/settings.json`, and is listed in the README.
- Only official Arch packages. Things that must match the user's Hyprland
  (plugins, the tray bridge) are compiled on their machine with gcc.
- US spelling ("color"). Plain wording in the UI and README: steps the user
  takes, not internals.
- README: update it with each user-visible change, including "If something
  goes wrong" and "Tested". Say plainly what has not been tried on a real
  computer.
- Commit messages: one short, plain subject line (e.g. "Run without Plasma").
- Don't run `rm` with variables in product scripts; prefer `mv -f`.

## Checks

From the repository folder:

```bash
bash -n install.sh bin/*
shellcheck -S warning install.sh bin/* share/kirkshell-session share/kirkshell-keyboard-wake
lua tests/config-test.lua
bash tests/keyboard-wake-test.sh
Hyprland --verify-config --config "$PWD/hypr/hyprland.lua"
```

Build the tray bridge to check it compiles:

```bash
gcc -O2 -Wall -Wextra -o /tmp/kirkshell-xembed-tray tray/xembed-tray.c $(pkg-config --cflags --libs xcb xcb-composite xcb-damage xcb-randr xcb-shape xcb-xfixes xcb-xtest libsystemd)
```

The shell can be run without a GPU under headless sway with a pretend
Hyprland IPC; there is no GPU for real Hyprland in test containers, so title
bars, the minimize animation and the lid can only be checked on real hardware.

## Things learned the hard way

- Hyprland lists X11 menus and tooltips (override-redirect windows) as clients
  but gives them no Wayland handle; `Tasks.windows` filters them out.
- Quickshell's tray can't send a context-menu call: right-click on an item
  without a menu calls `secondaryActivate()`.
- XWayland drops the first XTest event after it starts, and may drop requests
  sent right before a client disconnects (do a round trip first).
