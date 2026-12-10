# Kirkshell

Hyprland and Quickshell, set up to look and work like KDE Plasma, in the
[Kirkus](https://github.com/goseahawk/kirkus) style.

It uses the KDE apps you already have: Dolphin, Konsole, System Settings, Kate
and the rest. Your Plasma desktop stays as it is. You choose which one to use
on the login screen.

## Install

You need Arch Linux (or kirkus) with Plasma installed. Open Konsole and run:

```bash
curl -fsSL https://raw.githubusercontent.com/goseahawk/Kirkshell/HEAD/install.sh | bash
```

It asks for your password, to install a few packages and to add Kirkshell to
the login screen. When it is done:

1. Log out.
2. On the login screen, choose **Kirkshell** as the session.
3. Log in.

To go back to Plasma, log out and choose **Plasma** on the login screen.

## Update

```bash
kirkshell update
```

If your terminal says `kirkshell: command not found`, use
`~/.local/bin/kirkshell update`, or run the install line again.

## Remove

Log in to Plasma, then run:

```bash
kirkshell uninstall
```

Your settings, the Kirkus theme and the packages stay.

## What you get

- A panel at the bottom with the application launcher, virtual desktops,
  a task manager with pinned apps and window previews, the system tray
  (clipboard, network, Bluetooth, volume, battery and brightness, media,
  notifications), a clock with a calendar, and "Show Desktop".
- Windows float, as in Plasma, with title bars to minimize, maximize and
  close them. Double-click a title bar to maximize. Meta+arrow keys snap a
  window to half or a quarter of the screen.
- Display Settings, to turn screens on and off and set them up. Closing the
  laptop lid with a monitor plugged in turns the laptop screen off and keeps
  the monitor on, so you can use the laptop like a desktop computer.
- Notifications, volume and brightness pop-ups, a lock screen, a log out
  screen and Alt+Tab, all in the Kirkus style.
- KDE apps look and behave as they do in Plasma: the same colours, icons,
  fonts, file dialogs and "Open with" window.
- Your settings from System Settings: keyboard layout, mouse and touchpad,
  colours, fonts and pointer. Kirkus's touchpad settings carry over too
  (physical clicks ignored, tap to click).
- The same wallpaper as your Plasma desktop.

If your colours and icons are still KDE's default Breeze, the installer
switches KDE apps to the Kirkus theme (the old settings are kept in
`~/.local/state/kirkshell`). A colour scheme you picked yourself is left
alone. To skip the theme, install with
`curl -fsSL https://raw.githubusercontent.com/goseahawk/Kirkshell/HEAD/install.sh | bash -s -- --no-theme`.

## Keyboard shortcuts

Meta is the Windows key (the Command key on a Mac).

| Shortcut | Does |
| --- | --- |
| Meta | Application launcher |
| Alt+Space or Alt+F2 | Search |
| Meta+E | Dolphin |
| Ctrl+Alt+T | Konsole |
| Ctrl+Esc | System Monitor |
| Meta+. | Emoji selector |
| Meta+V | Clipboard history |
| Meta+N | Notifications |
| Meta+L | Lock the screen |
| Ctrl+Alt+Delete or the power button | Log out, restart or shut down |
| Alt+Tab, Alt+Shift+Tab | Switch windows |
| Alt+F4 | Close the window |
| Ctrl+Alt+Esc | Close a window that is stuck (click it) |
| Meta+Page Up | Maximize the window |
| Meta+Page Down | Minimize the window |
| Meta+D | Show the desktop |
| Meta+F | Tile the window, or float it again |
| Meta+Shift+F | Full screen |
| Meta+J | Split the tiles the other way |
| Meta+arrow keys | Snap the window to a half of the screen; two in a row for a quarter. The opposite arrow goes back |
| Meta+Alt+arrow keys | Go to the window in that direction |
| Meta+Shift+Left or Right | Move the window to another screen |
| Meta+drag | Move a window with the mouse (right button: resize) |
| Ctrl+F1 to Ctrl+F4 | Go to desktop 1 to 4 |
| Ctrl+Meta+Left or Right | Previous or next desktop |
| Ctrl+Meta+Shift+Left or Right | Take the window to the previous or next desktop |
| Meta+Shift+1 to 9 | Move the window to desktop 1 to 9 |
| Meta+1 to 9 | Open or switch to app 1 to 9 in the task manager |
| Meta+Alt+K | Next keyboard layout |
| Meta+P | Display Settings |
| Print or Meta+Shift+S | Screenshot of an area |
| Shift+Print | Screenshot of the whole screen |
| Meta+Print | Screenshot of the window |

Screenshots are saved in Pictures/Screenshots and copied, ready to paste.
The volume, brightness, keyboard light and media keys work as usual.

## Screens

Open **Display Settings** from the launcher, or press Meta+P. Click a screen
to change it:

- **Screen**: turn it on or off.
- **Show**: its own desktop, or the same picture as another screen.
- **Resolution**, **Refresh rate**, **Scale** (bigger text and windows) and
  **Orientation**.
- Drag the screens to put them where they are on your desk.

Then click **Apply**. If you do not click **Keep** within 15 seconds, the old
settings come back, in case a screen shows nothing.

Close the laptop's lid while a monitor is plugged in and the laptop screen
turns off; the monitor stays on and the computer stays awake. Open the lid
and the laptop screen comes back. Without a monitor, closing the lid puts the
computer to sleep, as before.

The Display and Touchpad pages of System Settings only work in Plasma. Use
Display Settings for screens. Touchpad settings you change in Plasma apply
here the next time you log in to Kirkshell.

## Your own settings

Right-click an app in the task manager or the launcher to pin it, add it to
Favorites or move it to another desktop. The arrow in the tray shows the
hidden icons; the pin button next to one keeps it on the panel.

Other settings are in `~/.config/kirkshell/settings.json`. Changes there apply
straight away:

| Setting | What it does |
| --- | --- |
| `desktops` | Number of virtual desktops (4) |
| `panelHeight` | Panel height in pixels (44) |
| `floatingPanel` | `true` for a panel with a gap around it, `false` for one at the edge |
| `clockFormat` | `""` follows your language, or `"24h"` or `"12h"` |
| `showDate`, `showSeconds` | What the clock shows |
| `wallpaper` | A picture file, for example `"/home/you/Pictures/beach.jpg"`. Empty: the same as Plasma |
| `pinned`, `favorites` | Apps in the task manager and in the launcher's Favorites, for example `"org.kde.kate.desktop"` |
| `hiddenTrayItems` | Tray icons to keep in the hidden icons, by name |
| `doNotDisturb` | `true` hides notifications as they come in |
| `tiling` | `true` tiles windows side by side instead of floating them (`false`). Run `kirkshell reload` after changing it |
| `titleBars` | `false` takes the title bars away (`true`). Run `kirkshell reload` after changing it |

Your own Hyprland settings and shortcuts go in
`~/.config/kirkshell/hyprland.lua`. It has examples, and updates never change
it. After editing it, run `kirkshell reload`.

The screen dims after 4½ minutes, locks after 5, turns off after 10, and the
computer sleeps after 15 when it is on battery. To change that, copy
`~/.local/share/kirkshell/hypr/hypridle.conf` to `~/.config/kirkshell/`, edit
the copy, and log out and in.

## If something goes wrong

- The panel is gone: run `kirkshell restart`.
- Windows have no title bars: run `kirkshell titlebars build` and read what
  it says. The title bars are made for your version of Hyprland. After a
  Hyprland update they are made again when you log in, which takes a minute
  or two; windows have no title bars until then.
- Kirkshell does not start, or a shortcut stopped working: log in to Plasma
  and run the install line again. It checks the settings, your own
  `hyprland.lua` included, and says what is wrong.
- To see what the panel reported: `journalctl --user -u kirkshell-shell`.

## Tested

Tested with Arch Linux packages from 1 December 2026 (Hyprland 0.57.2,
Quickshell 0.3.2, Plasma 6.8): the installer on new and existing accounts, the
settings checked by Hyprland itself, the title bars built for Hyprland 0.57.2,
and the panel, launcher, pop-ups, lock screen, log out screen and Display
Settings in a test session with pretend screens. It has not yet been run on a
real computer (title bars on windows, the lid and real screens included), so
please report what you find.
