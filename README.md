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

It asks for your password, to install a few packages, add Kirkshell to the
login screen and let a USB keyboard wake the computer. When it is done:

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

- A panel at the bottom with the application launcher, virtual desktops
  (once you add more than one),
  your pinned and open apps with window previews, the system tray
  (clipboard, network, Bluetooth, volume, battery and brightness, media,
  notifications), a clock with a calendar, and "Show Desktop". Drag the apps
  on the panel to change their order, and drag an app from the launcher to
  the panel to pin it.
- Windows float, as in Plasma, with title bars to minimize, maximize and
  close them; the close button is in your accent colour. Double-click a title
  bar to maximize. A minimized window goes into its icon on the panel, and
  comes back out of it. A maximized window floats with a gap round it, like
  the panel. Meta+arrow keys snap a window to half or a quarter of the screen.
  Apps that draw their own buttons, such as Firefox and Chrome, get no second
  title bar, and their own minimize button works.
- Icons on the desktop for the files in your Desktop folder, as in Plasma.
- Kirkshell Settings, for what System Settings can't change in Kirkshell:
  screens, touchpad, mouse, waking up with the keyboard, wallpaper, desktop
  icons, panel, windows and default apps.
- Closing the laptop lid with a monitor plugged in turns the laptop screen off
  and keeps the monitor on, so you can use the laptop like a desktop computer.
- A key press on a USB keyboard wakes the computer from sleep, even with the
  lid closed, on a Mac with Kirkus too.
- Notifications, volume and brightness pop-ups, a lock screen, a log out
  screen and Alt+Tab, all in the Kirkus style.
- KDE apps look and behave as they do in Plasma: the same colours, icons,
  fonts, file dialogs and "Open with" window.
- Your settings from System Settings: keyboard layout, colours, fonts and
  pointer. Mouse and touchpad settings are shared with Plasma both ways, and
  Kirkus's touchpad settings carry over too (physical clicks ignored, tap to
  click).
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
| Meta+E | File manager (Dolphin, unless you chose another) |
| Ctrl+Alt+T | Terminal (Konsole, unless you chose another) |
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
| Ctrl+F1 to Ctrl+F4 | Go to desktop 1 to 4 (once you have more than one) |
| Ctrl+Meta+Left or Right | Previous or next desktop |
| Ctrl+Meta+Shift+Left or Right | Take the window to the previous or next desktop |
| Meta+Shift+1 to 9 | Move the window to desktop 1 to 9 |
| Meta+1 to 9 | Open or switch to app 1 to 9 on the panel |
| Meta+Alt+K | Next keyboard layout |
| Meta+P | Display settings |
| Print or Meta+Shift+S | Screenshot of an area |
| Shift+Print | Screenshot of the whole screen |
| Meta+Print | Screenshot of the window |

Screenshots are saved in Pictures/Screenshots and copied, ready to paste.
The volume, brightness, keyboard light and media keys work as usual.

## Kirkshell Settings

Open **Kirkshell Settings** from the launcher or the panel. Its pages:

- **Displays** (also Meta+P): screens, see below.
- **Touchpad** and **Mouse**: tap to click, tap and drag, how to right-click,
  natural scrolling, pointer and scrolling speed. Each touchpad and mouse has
  its own settings: choose one under **Device**. Changes apply straight away.
  Plasma keeps the same settings, so they follow you between the two
  sessions. As in Plasma, a touchpad you can press down to click does not
  tap to click until you turn that on. On Kirkus, **Physical clicks** can
  ignore a touchpad's stuck or broken click; that applies from your next
  login.
- **Keyboard**: **Wake from sleep** lets a key press on a USB keyboard wake
  the computer, even with the lid closed. It is on unless you turn it off.
  On a Mac, Kirkus stops USB devices from waking it, because some Macs then
  wake up again right after going to sleep; Kirkshell lets USB keyboards
  wake it, and nothing else on USB. If your computer wakes up by itself
  right after going to sleep, turn this off. Keyboard layouts and typing
  speed are in System Settings.
- **Desktop**: the wallpaper, the desktop icons (on or off, their size, and
  which screen they are on), the panel and its clock.
- **Windows**: whether new windows float or tile, whether maximized windows
  keep a gap round them, the minimize animation, title bars, and the number
  of virtual desktops (one at first; with more, the panel shows them).
  Apps that draw their own minimize, maximize and close buttons get no title
  bar from Kirkshell: the page lists them, and you can add an app or give
  one its title bar back. Right-clicking an app on the panel does the
  same (**Show Title Bar**).
- **Default Apps**: the apps that open web links, folders, email links, text
  files, pictures, music, videos, PDFs and archives, and your terminal.
  **Other…** at the end of a list offers every app. These are the same
  settings as Plasma's Default Applications page, so a choice made in either
  one shows in both. Meta+E and Ctrl+Alt+T follow them, and apps that run in
  a terminal open in the one you chose.

Everything else (appearance, fonts, sound, network, Bluetooth and so on) is
in System Settings, at the bottom of the list. Its Display, Touchpad and Mouse
pages only work in Plasma.

`kirkshell settings touchpad` opens a page straight away (`displays`,
`touchpad`, `mouse`, `keyboard`, `desktop`, `windows` or `apps`).

### Screens

Click a screen on the Displays page to change it:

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
computer to sleep, as before. When it is asleep, a key press on a USB
keyboard wakes it, lid closed or not.

## Desktop icons

The files and folders in your Desktop folder show on the desktop, on one
screen: the top-left one, unless you choose another in Kirkshell Settings.

- Double-click an icon to open it (one click, if System Settings is set to
  open files with one click).
- Click to select an icon, Ctrl+click to select more, or drag over the
  desktop to select several.
- Drag icons to move them; they stay where you put them. Drop them on a
  folder to move them into it, or on an app such as Dolphin.
- Drop files from Dolphin onto the desktop to move, copy or link them there.
- Right-click an icon to open it with another app, copy it, rename it, move
  it to the trash or see its properties.
- Right-click the desktop for a new folder or text file, **Paste**, and
  **Sort Icons by Name**.
- After clicking the desktop: Delete moves the selected icons to the trash,
  F2 renames, Enter opens, and Ctrl+A, Ctrl+C, Ctrl+V and the arrow keys work
  as in Dolphin.

To hide the icons, change their size or put them on another screen, go to
Kirkshell Settings > **Desktop**.

## Your own settings

Right-click an app on the panel or in the launcher to pin it, add it to
Favorites or move it to another desktop. The arrow in the tray shows the
hidden icons; the pin button next to one keeps it on the panel.

Drag the apps on the panel to change their order. An open app you drop among
the pinned ones is pinned there. You can also drag an app from the launcher
to the panel to pin it where you drop it. Drop it on the desktop instead to
make a desktop shortcut.

Kirkshell Settings keeps its settings in `~/.config/kirkshell/settings.json`.
You can also change them there; changes apply straight away:

| Setting | What it does |
| --- | --- |
| `desktops` | Number of virtual desktops (1) |
| `panelHeight` | Panel height in pixels (44) |
| `floatingPanel` | `true` for a panel with a gap around it, `false` for one at the edge |
| `clockFormat` | `""` follows your language, or `"24h"` or `"12h"` |
| `showDate`, `showSeconds` | What the clock shows |
| `wallpaper` | A picture file, for example `"/home/you/Pictures/beach.jpg"`. Empty: the same as Plasma |
| `pinned`, `favorites` | Apps pinned to the panel and in the launcher's Favorites, for example `"org.kde.kate.desktop"` |
| `hiddenTrayItems` | Tray icons to keep in the hidden icons, by name |
| `doNotDisturb` | `true` hides notifications as they come in |
| `tiling` | `true` tiles windows side by side instead of floating them (`false`). Run `kirkshell reload` after changing it |
| `titleBars` | `false` takes the title bars away (`true`). Run `kirkshell reload` after changing it |
| `floatingMaximized` | `false` makes maximized windows fill the screen up to the panel, with no gap (`true`). Run `kirkshell reload` after changing it |
| `animateMinimize` | `false` turns off the animation of windows going into the panel when minimized (`true`) |
| `keyboardWake` | `false`: USB keyboards don't wake the computer from sleep (`true`) |
| `noTitleBar`, `withTitleBar` | Apps to show without a title bar, or with one after all, by window class, for example `"org.kde.dolphin"`. Run `kirkshell reload` after changing them |
| `desktopIcons` | `false` hides the icons on the desktop (`true`) |
| `desktopIconSize` | Size of the desktop icons in pixels (48) |
| `desktopIconsScreen` | The screen the desktop icons are on, for example `"DP-1"`. Empty: the top-left screen |

Your own Hyprland settings and shortcuts go in
`~/.config/kirkshell/hyprland.lua`. It has examples, and updates never change
it. After editing it, run `kirkshell reload`.

The screen dims after 4½ minutes, locks after 5, turns off after 10, and the
computer sleeps after 15 when it is on battery. To change that, copy
`~/.local/share/kirkshell/hypr/hypridle.conf` to `~/.config/kirkshell/`, edit
the copy, and log out and in.

## If something goes wrong

- The panel is gone: run `kirkshell restart`.
- Windows have no title bars, or an app's own minimize button does nothing:
  run `kirkshell titlebars build` and read what it says. Both are made for
  your version of Hyprland. After a Hyprland update they are made again when
  you log in, which takes a minute or two; until then they don't work.
- A window has two sets of minimize, maximize and close buttons, or none:
  right-click the app on the panel and click **Show Title Bar**.
- Kirkshell does not start, or a shortcut stopped working: log in to Plasma
  and run the install line again. It checks the settings, your own
  `hyprland.lua` included, and says what is wrong.
- Links still open in the browser you had before: choose your browser again
  in Kirkshell Settings > **Default Apps**. It now also changes the list of
  default apps that only Hyprland reads (`~/.config/hyprland-mimeapps.list`)
  and KDE's old browser setting, if you have them.
  `gio mime x-scheme-handler/https` shows which browser opens links.
- The computer wakes up again right after going to sleep: turn off **Wake
  from sleep** in Kirkshell Settings > **Keyboard**.
- A USB keyboard doesn't wake the computer: plug it straight into the
  computer. A monitor or dock may turn its USB ports off while the computer
  sleeps. On a Mac, `journalctl -b -u systemd-suspend` shows which keyboards
  could wake it the last time it went to sleep.
- To see what the panel reported: `journalctl --user -u kirkshell-shell`.

## Tested

Tested with Arch Linux packages from 1 December 2026 (Hyprland 0.57.2,
Quickshell 0.3.2, Plasma 6.8): the installer on new and existing accounts, the
settings checked by Hyprland itself, the title bars and the minimize part
built for Hyprland 0.57.2, default apps as KDE, GTK and xdg-utils apps see
them, and the panel, launcher, pop-ups, lock screen, log out screen, desktop
icons, drag and drop and Kirkshell Settings in a test session with pretend
screens, touchpads and mice, and waking up with a USB keyboard on the USB
devices of a pretend MacBook Air. It has not yet been run on a real computer
(the Meta key, title bars on windows, apps minimizing themselves, the minimize
animation, the lid, waking up with a keyboard, real screens and touchpads
included), so please report what you find.
