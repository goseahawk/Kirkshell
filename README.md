# Kirkshell

A desktop built on Hyprland and Quickshell, in the
[Kirkus](https://github.com/goseahawk/kirkus) style, with the
[Conflux](https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme) icons by
[MoshiurRahmanAdib](https://github.com/MoshiurRahmanAdib) (see
[Credits](#credits)).

It uses KDE apps: Dolphin, Konsole, Kate and the rest. It doesn't need
Plasma; if Plasma is installed, Kirkshell leaves it as it is, and you choose
which one to use on the login screen.

## Install

You need Arch Linux (or kirkus) with a login screen such as SDDM. Open a
terminal, such as Konsole, and run:

```bash
curl -fsSL https://raw.githubusercontent.com/goseahawk/Kirkshell/HEAD/install.sh | bash
```

It asks for your password, to install a few packages, add Kirkshell to the
login screen, make SDDM's look like Kirkshell's lock screen, and let a USB
keyboard wake the computer. When it is done:

1. Log out.
2. On the login screen, choose **Kirkshell** as the session (at the bottom
   left, with SDDM).
3. Log in.

To use Plasma again (if it's installed), log out and choose **Plasma** on the
login screen.

## Update

```bash
kirkshell update
```

If your terminal says `kirkshell: command not found`, use
`~/.local/bin/kirkshell update`, or run the install line again.

When an Arch update brings a new version of Hyprland, there is nothing to do:
once the update is done, Kirkshell gets the title bars ready for it by itself
in the background (a minute or two), and they are there the next time you log
in. Until then your windows keep the title bars they have. If you updated
outside Kirkshell, they are set up as you log in instead: a notification says
so, and they appear a minute or two later.

## Remove

Log out of Kirkshell, log in on a [text console](#text-console), then run:

```bash
kirkshell uninstall
```

The login screen you had before comes back. Your settings, the Kirkus theme,
the Conflux icons and the packages stay. To remove the icons too, first pick
others in the settings of the desktop you use now, then delete the folders
whose names start with `Conflux-Kirkshell` in `~/.local/share/icons`.

## Without Plasma

If you only use Kirkshell, you can remove Plasma:

1. Run `kirkshell update`, so Kirkshell has everything it needs without
   Plasma.
2. In Kirkshell, open Konsole and run:

   ```bash
   sudo pacman -Rsc plasma-workspace
   ```

   Before it removes anything, pacman lists what goes: Plasma, KWin, Plasma's
   pages in System Settings and the like (Kirkshell Settings has its own
   pages for what they did). Kirkshell's packages and your login
   screen stay. If an app you use is on the list, answer no, keep it with
   `sudo pacman -D --asexplicit spectacle` (with its name in place of
   spectacle) and run the line again. If your login screen is Plasma Login
   Manager, switch to SDDM first: `sudo pacman -S --needed sddm`, then
   `sudo systemctl enable --force sddm`.
3. Log out and log in again.

Without Plasma:

- Qt and KDE apps get your colors, fonts and icons from Kirkshell Settings
  through qt6ct. A KDE app that is open takes new colors, and folders in a
  new accent color, once you open it again.
- Open and Save windows are GTK's.
- Dolphin and other KDE apps open files with a double-click, even if you
  chose one click.
- Meta+. (the emoji selector) does nothing.

To get Plasma back: `sudo pacman -S plasma-meta`.

## Text console

For removing Kirkshell, or fixing it when it won't start, you don't need
another desktop:

1. On the login screen, press Ctrl+Alt+F3 (on a Mac keyboard, Ctrl+Alt+Fn+F3).
2. Type your user name, press Enter, then your password.
3. Run the commands, for example `kirkshell check`.
4. Type `logout`, then press Ctrl+Alt+F1 (or Ctrl+Alt+F2) for the login
   screen again.

If it says `kirkshell: command not found`, use `~/.local/bin/kirkshell`
instead.

## What you get

- A see-through panel at the bottom with the application launcher (the Kirkus
  bird, its head in your accent color), virtual desktops (once you add more
  than one), your pinned and open apps with window previews, the tray (your
  apps' icons, older apps' too, what is playing, the keyboard layout and the
  clipboard), Quick Settings and the clock. Drag the apps on the panel to
  change their order, and drag an app from the launcher to the panel to pin
  it.
- Quick Settings: click the button with the network, sound and battery icons
  to turn Wi-Fi, Bluetooth, Do Not Disturb and dark mode on or off, set the
  volume and the brightness, see which screens are on, lock the screen or
  shut down. The arrows open the full lists of networks, Bluetooth devices
  and sound outputs. Scroll on the button to change the volume, or
  middle-click it to mute.
- A launcher that starts with search: type to find apps, Kirkshell Settings
  pages, files and folders, to do sums, or to open a web address. Under the
  search box are your favorite apps, and the files you opened last or your
  folders. **All Apps** lists every app, by category.
- Click the clock for the calendar and your notifications. A dot next to the
  time says there are new ones.
- Windows float, with title bars to minimize, maximize and
  close them; the close button is in your accent color. Double-click a title
  bar to maximize. A minimized window goes into its icon on the panel, and
  comes back out of it. A maximized window floats with a gap round it, like
  the panel, and goes back to its own size when you drag it away. Meta+arrow
  keys snap a window to half or a quarter of the screen. As on other
  desktops, an app gets Kirkshell's title bar only if it asks for one: apps
  that draw their own title bar and buttons, such as Firefox, Chrome and
  GNOME's apps, get no second one, with nothing to set up, and their own
  minimize and maximize buttons work. An app with a setting for a system
  title bar (in Chrome: **Use system title bar and borders**) gets Kirkshell's
  when you turn it on. In some apps, Chrome among them,
  the maximize button always looks like the one that restores the size
  (Hyprland only draws their windows right that way), but it works both
  ways, every time. A window that opens as big as the screen opens
  maximized, one that would be too big for it is made to fit, and one that
  fills the screen counts as maximized, so its button makes it smaller: back
  to its own size, or to the middle of the screen if it was never smaller.
- Apps that remember their window's size open again as you left them:
  maximized if they were, and otherwise as big as they were, also after you
  log out. (A few apps, on any desktop, always start at the same size.)
- Swipe up with three or four fingers on the touchpad to see all your
  windows side by side. They follow your fingers, so you can stop halfway or
  go back. Click a window to bring it to the front; swipe down, press Esc or
  click the background to put them all back. Arrow keys and Enter pick a
  window too, and the middle button closes one. Meta+W (or the Mission
  Control key on an Apple keyboard) does the same as the swipe. Each screen
  shows the windows of its own desktop. Swiping sideways still switches
  desktops.
- Icons on the desktop for the files in your Desktop folder.
- The [Conflux](https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme)
  icons, by MoshiurRahmanAdib, for apps, files and folders: on the panel, in
  the launcher, on the desktop and in your apps. Folders are in your accent
  color and change with it, and so do the icons of file managers such as
  Dolphin.
- One set of line icons, [Lucide](https://lucide.dev), on everything of
  Kirkshell's own: the panel, buttons, menus, pop-ups, notifications and
  Kirkshell Settings, and the lock, login and log out screens. How strong the
  signal is, how loud the sound and how full the battery show in the icons
  themselves, and the battery's turns red when it is low.
- Kirkshell Settings, for your screens, sound, network, Bluetooth, printers,
  power, notifications, colors, fonts, icons, touchpad, mouse, keyboard,
  wallpaper, desktop icons, panel, windows, default apps, startup apps,
  accounts, language, the date and time, and the computer's name: you don't
  need Plasma's System Settings.
- Closing the laptop lid with a monitor plugged in turns the laptop screen off
  and keeps the monitor on, so you can use the laptop like a desktop computer.
  It stays awake, also once the screens turn off when you leave it alone.
- A key press on a USB keyboard wakes the computer from sleep, even with the
  lid closed, on a Mac with Kirkus too.
- A lock screen with a big clock over your wallpaper, blurred, and your
  picture (choose one in Kirkshell Settings > **Users**; without one, it is
  the Kirkus bird). Its buttons for restarting and shutting down ask for a
  second click, because apps can't ask you to save there.
- A login screen to match, with SDDM: your wallpaper, your picture, the clock
  and your accent color are there before you log in, and follow when you
  change them. It is on every monitor, and what you type shows on all of
  them, so it doesn't matter if one is a laptop with its lid closed. Other
  accounts, with looks of their own, are at the bottom, and so is the desktop
  to log in to.
- A log out screen, notifications, volume and brightness pop-ups, Alt+Tab,
  and the password prompt for when an app needs an administrator's
  permission, all in one style: rounded, in light or dark, with the accent
  color you choose.
- Words that are easy to read, in light and dark mode and with any accent
  color: on buttons, in lists, on pop-ups over a bright window, and under the
  desktop icons on a bright wallpaper. Where the accent color is behind white
  words, it is a little deeper.
- Your colors, icons and fonts in your apps too: KDE and other Qt apps, GTK
  apps and GNOME-style ones. GTK and GNOME-style apps also get round
  minimize, maximize and close buttons like those on Kirkshell's title bars,
  and the code in Kate and KWrite gets colors to match (see
  [Colors in apps](#colors-in-apps)).
- Your keyboard layouts, colors, fonts, icons, pointer, mouse and touchpad
  settings and default apps stay as you had them, and so does your
  wallpaper until you choose another. If you never chose one, it is Kirkus's:
  dark in dark mode, light in light mode. Kirkus's touchpad settings carry
  over too (physical clicks ignored, tap to click).

Kirkshell starts out dark, with a purple accent color. If your colors are
still KDE's default Breeze, the installer switches KDE apps to the Kirkus
theme's too (the old settings are kept in `~/.local/state/kirkshell`). A
color scheme or an accent color you picked yourself is left alone. (Kirkshell
used to start out orange: if you never picked an accent color, updating
changes it to purple, once.)

The icons are Conflux. The installer downloads them from their author's page
on GitHub (about 5 MB) and uses them, once, in place of KDE's Breeze icons
and the Kirkus theme's, which Kirkshell had before. Icons you picked yourself
are kept, and so are all icons if you use a color scheme of your own.

The font is Google Sans: the installer downloads it from Google Fonts (it is
free, but not an Arch package) and uses it wherever the font is still KDE's
default, Noto Sans; a font you picked yourself is kept. The clock on the lock
and login screens uses DM Sans, which comes the same way.

Choose light mode, another accent color, other icons or another font any time
in Kirkshell Settings > **Appearance**, where you can also go back to the
login screen you had. To skip the theme, the icons, the fonts and the login
screen, install with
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
| Meta+. | Emoji selector (comes with Plasma) |
| Meta+V | Clipboard history |
| Meta+N | Calendar and notifications |
| Meta+L | Lock the screen |
| Ctrl+Alt+Delete or the power button | Log out, restart or shut down (the power button can do something else: Kirkshell Settings > Power) |
| Alt+Tab, Alt+Shift+Tab | Switch windows |
| Meta+Q or Alt+F4 | Close the window |
| Ctrl+Alt+Esc | Close a window that is stuck (click it) |
| Meta+F or Meta+Page Up | Maximize the window, or make it its size from before (as the maximize button does) |
| Meta+Page Down | Minimize the window |
| Meta+D | Show the desktop |
| Meta+W | See all windows side by side (or swipe up with three or four fingers) |
| Meta+T | Tile the window, or float it again |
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
| Meta+Alt+K | Next keyboard layout (or click the layout on the panel) |
| Meta+P | Display settings |
| Print or Meta+Shift+S | Screenshot of an area |
| Shift+Print | Screenshot of the whole screen |
| Meta+Print | Screenshot of the window |

Screenshots are saved in Pictures/Screenshots and copied, ready to paste.
The volume, brightness, keyboard light and media keys work as usual.

## Kirkshell Settings

Open **Kirkshell Settings** from the launcher or the panel. Its pages:

- **Displays** (also Meta+P): screens, see below.
- **Sound**: where sound plays and records (click a device to use it), how
  loud each device and app is, and each sound card's profile, such as HDMI or
  a headset's microphone. The volume keys change the device you chose.
- **Network**: Wi-Fi on or off, the networks around (click one to join it),
  the networks you have joined and whether to join them again by themselves,
  and your VPNs. **Edit Connections…** is there for the rest, such as adding
  a VPN or a fixed IP address.
- **Bluetooth**: Bluetooth on or off, your devices (connect, disconnect,
  forget) and **Add a device** to pair a new one.
- **Printers**: printers on your network and USB printers show up by
  themselves. Click one to make it the default, print a test page, resume it
  when it has stopped, add one found on the network for good, or remove it.
  **Printing now** lists print jobs, to cancel them. On a computer without
  printing, **Set Up Printing** installs it (CUPS) and turns it on. An older
  printer that needs a driver: **Other Printers…** opens the printing
  system's own page in your browser.
- **Power**: when the screen dims, locks and turns off, and when the computer
  sleeps, on battery and plugged in; what the power button does; the power
  profile; and the low battery warning.
- **Notifications**: do not disturb, how long pop-ups stay, which corner they
  go in, and which apps pop up.
- **Appearance**: light or dark mode and the accent color (dark and purple to
  start with), fonts, icons and the mouse pointer. Apps use them too, see
  below. Next to Conflux, whose folders are in the accent color, **Icons**
  lists the other icon themes on your computer (they are for apps, files and
  folders: Kirkshell's own buttons and menus keep their line icons).
  **Reduce transparency** makes the panel and pop-ups solid, with no blur
  behind them: easier to read, and easier on an older computer.
  **Match the lock screen** gives the login screen (SDDM's) the look of the
  lock screen, for everyone who uses the computer; **Preview** shows it. A
  login screen picked elsewhere, in Plasma's System Settings or with Kirkus's
  `kirk-login-theme`, is used once you turn this off.
- **Touchpad** and **Mouse**: tap to click, tap and drag, how to right-click,
  natural scrolling, pointer and scrolling speed. Each touchpad and mouse has
  its own settings: choose one under **Device**. Changes apply straight away.
  A touchpad you can press down to click does not tap to click
  until you turn that on. On Kirkus, **Physical clicks** can
  ignore a touchpad's stuck or broken click; that applies from your next
  login.
- **Keyboard**: your layouts (add them, put them in order, and choose the
  keys that switch between them; with more than one, the panel shows the one
  in use), key repeat and NumLock. **Wake from sleep** lets a key press on a
  USB keyboard wake the computer, even with the lid closed. It is on unless
  you turn it off. On a Mac, Kirkus stops USB devices from waking it, because
  some Macs then wake up again right after going to sleep; Kirkshell lets USB
  keyboards wake it, and nothing else on USB. If your computer wakes up by
  itself right after going to sleep, turn this off.
- **Desktop**: the wallpaper, the desktop icons (on or off, their size, and
  which screen they are on), whether one click opens a file, the panel (its
  height, whether it floats, the apps next to the launcher or in the middle,
  and a button that shows the desktop) and its clock.
- **Windows**: whether new windows float or tile, whether maximized windows
  keep a gap round them, the minimize animation, whether the window you are
  using has an outline in the accent color or a faint one, title bars, and
  the number of virtual desktops (one at first; with more, the panel shows
  them).
  To give an app a title bar it doesn't ask for, or take one away,
  right-click the app on the panel and click **Show Title Bar**. The page
  lists the apps you changed; click one to go back to what it asks for.
- **Default Apps**: the apps that open web links, folders, email links, text
  files, pictures, music, videos, PDFs and archives, and your terminal.
  **Other…** at the end of a list offers every app. Meta+E and Ctrl+Alt+T
  follow them, and apps that run in a terminal open in the one you chose.
- **Startup Apps**: the apps that start by themselves when you log in. Turn
  one off or on, add an app, or remove one you added. Changes apply from
  your next login.
- **Users**: your name, picture and password, and whether you are logged in
  automatically when the computer starts (with the SDDM login screen). Below,
  the other accounts: their password, whether they are an administrator (who
  may change the computer's settings), and removing them, with or without
  their files. **Add Account…** adds one.
- **Region & Language**: the language apps show their words in, and the
  formats for dates, times, numbers and money (with an example). A
  format the computer doesn't have yet is added to it first. Apps use them
  from your next login.
- **Date & Time**: the time zone, setting the time from the internet or by
  hand, and a 12- or 24-hour clock (on the panel and the lock and login
  screens).
- **About**: the computer's name (what other devices on your network see),
  its maker and model, processor, memory, graphics and disk, and the versions
  of Arch, Kirkshell, Hyprland and Quickshell. **Copy Details** copies it all,
  for asking for help.

Changes to the whole computer (adding a language, the time zone, the login
screen, someone else's account, setting up printing and so on) ask for an
administrator's password. Your own password asks for your current one.

`kirkshell settings sound` opens a page straight away (`displays`, `sound`,
`network`, `bluetooth`, `printers`, `power`, `notifications`, `appearance`,
`touchpad`, `mouse`, `keyboard`, `desktop`, `windows`, `apps`, `startup`,
`users`, `region`, `datetime` or `about`).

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
turns off; the monitor stays on and the computer stays awake, also once the
screens turn off when you leave it alone. It only goes to sleep when
Kirkshell Settings > **Power** says so. If the monitor is unplugged (or stops
answering) while the lid is closed, the computer stays awake until the
monitor is back or you open the lid; on battery it goes to sleep after a
minute without a key press. Open the lid and the laptop screen comes back,
and the other screens turn on, as they do for a key press. Without a
monitor, closing the lid puts the computer to sleep, as before. Log out with
the lid closed and the computer stays awake until the login screen is on the
monitor. When it is asleep, a key press on a USB keyboard wakes it, lid closed
or not.

### Colors in apps

What you choose on the Appearance page is for your apps too:

- **KDE's apps** (Dolphin, Konsole, Kate) and others made with Qt take all of
  it. So does the code in Kate and KWrite, unless you picked a theme for it
  there. To have Kirkshell's colors again: **Settings** > **Configure
  Kate…** > **Color Themes**, and choose **Follow System Color Scheme**.
- **GTK apps and GNOME-style apps** take all of it, and have round minimize,
  maximize and close buttons like those on Kirkshell's title bars. A
  GNOME-style app that is open goes from light to dark and back straight
  away, but takes a new accent color once you open it again.
- **Chrome and Chromium** have colors and buttons of their own until you
  choose Kirkshell's: in the browser, **Settings** > **Appearance** >
  **Theme** > **Use GTK**.
- **Firefox** follows light and dark mode, in its own grays. With the Conflux
  icons, its window buttons have the same signs as Kirkshell's title bars.
- **Apps from Flathub** (Flatpak) only follow light and dark mode.

Your own styles for GTK apps go in `gtk.css` in `~/.config/gtk-3.0` and
`~/.config/gtk-4.0`. Kirkshell keeps its own in `kirkshell.css` next to it,
and adds a line for that at the top of `gtk.css` while you are logged in. It
takes the line out when you log out, so that Plasma keeps its own look.

## Desktop icons

The files and folders in your Desktop folder show on the desktop, on one
screen: the top-left one, unless you choose another in Kirkshell Settings.

- Double-click an icon to open it (or click once, if you chose that in
  Kirkshell Settings > **Desktop**).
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
| `panelHeight` | Panel height in pixels (48) |
| `floatingPanel` | `true` for a panel with a gap around it, `false` for one at the edge |
| `centerApps` | `true` puts the apps in the middle of the panel instead of next to the launcher (`false`) |
| `showDesktopButton` | `true` puts a button that shows the desktop at the right end of the panel (`false`) |
| `reduceTransparency` | `true` makes the panel and pop-ups solid, with no blur behind them (`false`). Run `kirkshell reload` after changing it |
| `accentBorder` | `true` outlines the window you are using in the accent color instead of a faint line (`false`). Run `kirkshell reload` after changing it |
| `clockFormat` | `""` follows your language, or `"24h"` or `"12h"` |
| `showDate`, `showSeconds` | What the clock shows |
| `wallpaper` | A picture file, for example `"/home/you/Pictures/beach.jpg"`. Empty: the one you chose in Plasma, or else Kirkus's, which is light in light mode |
| `pinned`, `favorites` | Apps pinned to the panel and in the launcher's Favorites, for example `"org.kde.kate.desktop"` |
| `hiddenTrayItems` | Tray icons to keep in the hidden icons, by name |
| `doNotDisturb` | `true`: only urgent notifications pop up; the rest go straight to the list |
| `notificationSeconds` | How long notifications pop up, in seconds (5). Long ones stay up to twice as long |
| `notificationPosition` | Where they pop up: `"bottom-right"`, `"top-right"`, `"top-left"` or `"bottom-left"` |
| `mutedApps` | Apps whose notifications go straight to the list without popping up, by desktop file or app name, for example `"org.kde.konsole"` |
| `tiling` | `true` tiles windows side by side instead of floating them (`false`). Run `kirkshell reload` after changing it |
| `titleBars` | `false` takes the title bars away (`true`). Run `kirkshell reload` after changing it |
| `floatingMaximized` | `false` makes maximized windows fill the screen up to the panel, with no gap (`true`). Run `kirkshell reload` after changing it |
| `animateMinimize` | `false` turns off the animation of windows going into the panel when minimized (`true`) |
| `keyboardWake` | `false`: USB keyboards don't wake the computer from sleep (`true`) |
| `noTitleBar`, `withTitleBar` | Apps to show without a title bar, or with one, against what they ask for, by window class, for example `"org.kde.dolphin"`. Run `kirkshell reload` after changing them |
| `desktopIcons` | `false` hides the icons on the desktop (`true`) |
| `desktopIconSize` | Size of the desktop icons in pixels (48) |
| `desktopIconsScreen` | The screen the desktop icons are on, for example `"DP-1"`. Empty: the top-left screen |
| `lockAfter`, `screenOffAfter` | Seconds before the screen locks (300) and turns off (600) when you leave the computer alone. 0: never |
| `sleepOnBattery`, `sleepPluggedIn` | Seconds before the computer sleeps, on battery (900) and plugged in (0: never) |
| `dimScreen` | `false`: the screen doesn't dim before it locks or turns off (`true`) |
| `powerButton` | What the power button does: `"logout"` (the log out screen), `"sleep"`, `"lock"`, `"shutdown"` or `"nothing"` |
| `lowBattery` | A warning when the battery is down to this many percent (10). 0: no warning |

Some pages keep their settings where other desktops and apps read them
too:

| Page | Kept in |
| --- | --- |
| Region & Language | `~/.config/plasma-localerc` (`LANG` under `[Formats]`, `LANGUAGE` under `[Translations]`), read by Kirkshell as you log in |
| Appearance, for the login screen | `/etc/sddm.conf.d/zz-kirkshell-theme.conf` (which one SDDM shows), and `/var/lib/kirkshell/login` (each account's wallpaper, colors and clock for it) |
| Startup Apps | `~/.config/autostart` (an app turned off there has `Hidden=true`) |
| Users | AccountsService (your name and picture), and for automatic login `/etc/sddm.conf.d/kirkshell-autologin.conf` |
| Printers | The printing system (CUPS); your default printer in `~/.cups/lpoptions` |
| Date & Time | The computer's time zone and clock (`timedatectl`) |
| About | The computer's name (`hostnamectl`) |

Your own Hyprland settings and shortcuts go in
`~/.config/kirkshell/hyprland.lua`. It has examples, and updates never change
it. After editing it, run `kirkshell reload`.

The screen dims after 4½ minutes, locks after 5, turns off after 10, and the
computer sleeps after 15 when it is on battery. Change that in Kirkshell
Settings > **Power**. To write the settings yourself instead, run
`kirkshell idle config > ~/.config/kirkshell/hypridle.conf`, edit that file,
and log out and in. To go back to the Power page's settings, remove the file
and log out and in. A file made before 16 December 2026 lacks two rules:
going to sleep when the charger is unplugged after the computer was left
alone, and a minute after the monitor and charger are unplugged with the lid
closed. Make it again the same way and copy your changes over.

## If something goes wrong

- The panel is gone: run `kirkshell restart`.
- The launcher or Quick Settings open slowly, or moving windows isn't
  smooth: turn on **Reduce transparency** in Kirkshell Settings >
  **Appearance**. The blur behind them is the part of the look that an older
  computer's graphics have the most work with.
- Something is hard to read: turn on **Reduce transparency**, so that nothing
  shows through the panel and pop-ups, or choose a bigger font size, both in
  Kirkshell Settings > **Appearance**.
- The panel's bell, network, volume and battery icons are gone: they are now
  in two places. Your notifications are behind the clock, the rest behind
  the button next to it. The button that shows the desktop is off unless you
  turn it on in Kirkshell Settings > **Desktop**; Meta+D does the same.
- The font isn't Google Sans, or the clock on the lock or login screen isn't
  thin: run `kirkshell update` (the fonts are downloaded then, if that failed
  before). Fonts for everything else are in Kirkshell Settings >
  **Appearance**.
- The icons aren't Conflux, or folders aren't in your accent color: run
  `kirkshell update`, or pick **Conflux** in Kirkshell Settings >
  **Appearance** > **Icons**. Both download the icons if that failed before.
- **Qt6 Settings** or **Manage Printing** isn't in the launcher: Kirkshell
  Settings does what they do. If you still need one, run `qt6ct` in Konsole,
  or open `http://localhost:631` in your browser.
- An open app keeps its old colors, or its folders keep theirs, after you
  picked others: close the app and open it again.
- Chrome's window buttons or colors don't match the rest: in Chrome, choose
  **Settings** > **Appearance** > **Theme** > **Use GTK**.
- The code in Kate or KWrite isn't in colors to match: choose **Follow System
  Color Scheme** in **Settings** > **Configure Kate…** > **Color Themes**.
- A GTK or GNOME-style app has gray colors or other window buttons: run
  `kirkshell restart`, then open the app again. (An app from Flathub only
  follows light and dark mode.)
- An app's, a file's or a folder's icon looks wrong, or you like others
  better: pick other icons in the same place, such as KDE's Breeze. Please
  report icons that look wrong here, not to Conflux's or Lucide's authors:
  Kirkshell changes a few things about them (see [Credits](#credits)).
- An older app's icon is missing from the tray: run `kirkshell tray build`
  and read what it says, then log out and in again.
- An older app's tray menu stays open: pick an item, or click the app's icon
  again. These menus don't work with the keyboard.
- Windows have no title bars, Firefox and Chrome get a second one, or an
  app's own minimize or maximize button does nothing: run
  `kirkshell titlebars build` and read what it says. Both are made for
  your version of Hyprland, and made again by themselves when Hyprland is
  updated. If that doesn't work (with no network, say), a notification tells
  you, and Kirkshell tries again every hour. To see what happened:
  `journalctl --user -u kirkshell-titlebars`. Built by hand right after an
  update, they are for the new Hyprland: log out and in again to use them.
- An app's own minimize or maximize button does nothing, its maximize button
  doesn't make its window smaller, or the border doesn't fit round a window
  that draws its own buttons (a gap above it, cut off on the right): run
  `kirkshell update`, then `hyprctl plugin list`. It should list
  kirkshell-minimize with version 2.6; if it lists an older version, log out
  and in again. Then close the app and open it again. If it still doesn't
  work, run `hyprctl clients` and report what it shows for that app's window.
- An app opens maximized, though its window was smaller when you closed it:
  Kirkshell used to tell every app that its window was maximized, and some
  still remember that. Make the window smaller with its maximize button, then
  close it: from then on it opens as you leave it.
- A window has two sets of minimize, maximize and close buttons, or none:
  right-click the app on the panel and click **Show Title Bar**. If the app
  has a setting for its title bar (in Chrome: **Use system title bar and
  borders**), you can change that instead; if its window stays the same,
  close the app and open it again. Please report apps that get the wrong
  one.
- Kirkshell does not start, or a shortcut stopped working: run
  `kirkshell check` (on a [text console](#text-console) if Kirkshell won't
  start). Hyprland checks the settings, your own `hyprland.lua` included, and
  it says what is wrong. To edit your file there: `nano ~/.config/kirkshell/hyprland.lua`.
  If Kirkshell's own files are broken, run the install line again; it puts
  them back and checks the settings too.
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
- The computer went to sleep and won't wake up, so you have to hold the power
  button to turn it off: next time, try opening the lid to wake it. If that
  doesn't work either, run these after it has started again and report what
  they show:
  `journalctl -b -1 -u systemd-logind -u systemd-suspend` (why it went to
  sleep, and whether it woke up) and `journalctl -b -1 -k -n 50` (the last
  things the computer itself said).
- You can't log in on Kirkshell's login screen, or it looks wrong: on a [text
  console](#text-console), run `kirkshell login-screen off`, then
  `sudo reboot`. The login screen you had before is back. Please report what
  `journalctl -b -1 | grep sddm-greeter` shows.
- The login screen doesn't look like the lock screen: turn on **Match the
  lock screen** in Kirkshell Settings > **Appearance**. If that isn't there,
  your login screen isn't SDDM; if it can't be turned on, run
  `kirkshell update` first. The login screen gets your wallpaper and colors a
  few seconds after you log in to Kirkshell, or change them; before the first
  time it is plain. With **Reduce transparency**, both screens are.
- The computer goes to sleep with the lid closed while a monitor is in use:
  run `systemctl --user status kirkshell-lid` (it should say "active") and
  `systemd-inhibit --list` (Kirkshell should be listed with
  "handle-lid-switch").
- The screens stay black after you log out with the lid closed (opening the
  lid brings the login screen back): the computer went to sleep before the
  login screen came on. Kirkshell waits up to a minute for it. After logging
  in again, run `journalctl --user -b -u kirkshell-lid` (the last line says
  when and why Kirkshell let go of the lid) and
  `journalctl -b -u systemd-logind` (whether the computer went to sleep), and
  report what they show.
- Swiping up with three or four fingers doesn't show your windows: try
  Meta+W. If Meta+W works, run `kirkshell check` and read what it says; if
  neither works, run `kirkshell restart`. Windows that show only their app's
  icon instead of what is in them: report which apps they are.
- A change in Kirkshell Settings that needs an administrator's password
  says "Kirkshell's helper is missing": run `kirkshell update`. It installs
  the helper (`/usr/local/lib/kirkshell/kirkshell-admin`) and the rules for
  its password prompts.
- No printers show up: check that the printer is on and on the same network
  (or plugged in with USB), then wait a minute. `lpstat -l -e` lists the
  printers the computer can see. A printer that is listed but won't add may
  need a driver: use **Other Printers…** on the Printers page.
- Apps still use the old language or formats after you changed them: log
  out and in again. `locale` shows what apps get.
- The Users page has no switch for logging in automatically: it is there
  with the SDDM login screen only.
- After changing your password, apps ask for your old one to open saved
  passwords (KDE Wallet): type the old one there, or change the wallet's
  password in KDE Wallet Manager.
- To see what the panel reported: `journalctl --user -u kirkshell-shell`.

## Tested

Tested with Arch Linux packages from 1 December 2026 (Hyprland 0.57.2,
Quickshell 0.3.2, Plasma 6.8, SDDM 0.21): the installer on new and existing
accounts, with Plasma and after removing it as described above, the settings
checked by Hyprland itself, the title bars and the part for apps' own title
bars and buttons built for Hyprland 0.57.2, a new build of that part replacing
the old one (with a pretend compiler), both built ahead for a new Hyprland
while the old one still runs and moved in at the next login (the real ones,
and with a pretend Hyprland, pacman, git and compiler: waiting for pacman to
finish, the network coming up late, a failed build tried again), the Settings
page while they are being set up, all of Kirkshell in the real Hyprland on a
pretend graphics card (title bars, the minimize buttons of Chromium 159,
Firefox 161 and the GNOME calculator and their icons on the panel, a window
too big for the screen and one almost as tall as it, Konsole, Dolphin, Kate,
Chromium, Firefox, the GNOME
calculator and small GTK 3 and GTK 4 test apps closed and opened again at
their size and maximized, their own maximize buttons, dragging a maximized
window away, full screen, tiling, KDE's file window, and an update while apps
were open), maximizing (apps' own buttons too, with pretend apps), the
maximize and restore buttons of Chromium 159 (and double clicks on its tabs
bar) and an Electron 44 app with a pretend Hyprland, which title bar Firefox
161, Chromium 159 (with its own title bar and with the system one), Konsole,
Kate, System Settings and foot ask for in a test session (Chromium, Firefox
and Konsole as X11 apps too), quick tiling, the lid, screens and sleep with a
pretend Hyprland, lid and battery, logging out with the lid closed (with a
pretend lid, monitors and login screen), the idle settings read by hypridle
0.1.8, default apps as KDE, GTK and xdg-utils apps see them, color schemes put
in place the same way as Plasma's own tool does it, Dolphin's colors and icons
in light and dark mode without Plasma, the Conflux icons (downloaded from
their author's page by the installer and by an update, also after a download
that stopped halfway, with no connection, and with a server that doesn't
answer; icons picked by hand kept; how KDE's, other Qt, GTK 3 and GTK 4 apps
find every icon in Conflux and Breeze, at each size; folders in a new accent
color on the desktop, on the panel and in Dolphin, with the part of Plasma
that sets the look of Qt apps and without it), the colors and window buttons
of GTK and GNOME-style apps (GTK 3's and GTK 4's demos, a test app with every
GNOME-style control, the GNOME calculator and Chromium with **Use GTK**), the
signs on Firefox's window buttons, and the colors of Konsole and of the code
in Kate (all of these in light and dark mode, with several accent colors, also
changed while the apps were open, with that part of Plasma and without it),
the line icons (each one compared with Lucide's own picture of it, and looked
at on the panel, in every pop-up, menu and settings page and on the lock,
login and log out screens, in light and dark mode, on a normal and a sharp
screen, with a low battery too), Kirkus's wallpaper in light and dark mode
(switched with the desktop in view, on one and two screens and on a sharp one)
and the names of files on it, on a bright photo and on a dark one,
KDE's own look for GTK apps back once Kirkshell's is taken away, a first
session without Plasma (with the installer's colors and with none set), the
purple accent color set by the installer and by an update (and one picked by
hand kept), Google Sans downloaded and set as the font by the installer (and a
font picked by hand kept), DM Sans downloaded for the lock screen's clock (and
the installer going on without it), the helper for changes to the whole
computer on a pretend system (languages, automatic login, the login screen,
setting up printing, passwords and new accounts) and for real in the test
system (adding languages, the login screen), the password prompt each of its
changes asks for, the login screen in SDDM's own login program (on one and two
pretend monitors, from 1024x600 to 4K, unplugged and plugged in while it is
shown; logging in, a wrong password, no password, a locked account, other
accounts, picking the desktop, keyboard layouts, Caps Lock and Qt's on-screen
keyboard, all with a stand-in for the part of SDDM that checks passwords), how
it gets your wallpaper, picture, colors and clock from a real Hyprland
session, its preview, and turning it on (by the installer and by an update),
off and removing it, the accounts read from and changed through
AccountsService (a name and a picture), print jobs and test pages with CUPS
2.4 and a pretend printer on the network, and the panel, launcher, Quick
Settings, the other pop-ups, notifications, lock screen and log out screen in
light and dark mode and with Reduce transparency, how well every word on them
and in Kirkshell Settings can be read (a contrast of at least 4.5 to 1, with
five accent colors, worked out for a white or a black window behind the
pop-ups, and on a very bright wallpaper), desktop icons, drag and drop, the
password prompt (with a pretend request), older apps' tray icons and Kirkshell
Settings in a test session with pretend screens, touchpads, mice, keyboards,
networks, Bluetooth devices, speakers, tray icons and a pretend music player
(startup apps turned off and removed for real there; that session can't blur
what is behind the panel and pop-ups), the window overview in that session
(opening and closing, following a pretend swipe, a quick flick, the pointer,
clicks; pretend windows, so no pictures of them), and waking up with a USB
keyboard on the USB devices of a pretend MacBook Air.

Not yet checked on a real computer: the Conflux icons and the colors and
window buttons of GTK and GNOME-style apps with all the apps you may have, how
those look in Plasma after using Kirkshell, how sharp the line icons are on
your screens, how the light wallpaper looks on them, the blur behind the
panel, pop-ups
and the log out screen (darker than what is behind it in dark mode, to keep
words easy to read), and how fast they open on a 2015 MacBook Air, windows'
rounded corners, shadows and outline, title bars on windows and which apps get
one, the title bars made again by themselves after a real Hyprland update,
apps minimizing and maximizing themselves, the border round Chrome and other
apps that draw their own buttons, apps opening again at the size they had, an
update loading the new part for apps' own title bars and buttons without
logging out, clicking a window behind a maximized one, the minimize animation,
older apps' tray icons, the window overview with a real touchpad and the
pictures of real windows, how smooth it is on a 2015 MacBook Air, the lid and
staying awake with it closed (also while logging out), waking up with a
keyboard, a real password request, real screens and touchpads included, and
from Kirkshell Settings: setting the time zone and the time, changing a
password, adding and removing accounts, automatic login, setting up printing,
adding a printer, a real printer, and the computer's name; and the login
screen: logging in with it for real, on your monitors with the lid closed,
after logging out of Kirkshell too. Please report what you find.

## Credits

**The icons of apps, files and folders are
[Conflux](https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme), by
[MoshiurRahmanAdib](https://github.com/MoshiurRahmanAdib)**, under the
[GNU GPL 3.0](https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme/blob/main/LICENSE).
Some are original, some are based on apps' official logos, and some are taken
and changed from other icon themes: WhiteSur, McMuse, Kora, MoreWaita,
MacTahoe, Papirus, Cutefish, Deepin, Stylish Icon Theme, Plane, Fluent, Win11
Icon Theme and Mojave CT. Conflux's
[CREDITS.md](https://github.com/MoshiurRahmanAdib/Conflux-Icon-Theme/blob/main/CREDITS.md)
says which came from where, with links. Logos and product names belong to
their owners.

They are not in this repository. The installer downloads them from their
author's page and puts them in `~/.local/share/icons/Conflux-Kirkshell`, with
their license and credits. There Kirkshell changes a few things, which its
author has no part in:

- Folders and the icons of file managers are drawn in your accent color.
- A few folders still have an older drawing in Conflux. They get its newer
  one, so that all folders look alike.
- A few files are written differently, so that KDE and other Qt apps draw
  them right.
- Conflux doesn't support KDE apps yet. In Kirkshell's copy, KDE's Breeze
  icons are there for everything Conflux has no icon for, and for apps'
  buttons, menus and star ratings. The signs for minimizing, maximizing and
  restoring windows are Kirkshell's own.
- Some apps' icons are there under more names.

**The line icons on Kirkshell's panel, buttons, menus and settings, and on the
lock, login and log out screens, are [Lucide](https://lucide.dev)**, by
[Lucide's contributors](https://github.com/lucide-icons/lucide/graphs/contributors),
under the [ISC License](https://lucide.dev/license). Some of them come from
[Feather](https://feathericons.com), by Cole Bemis, under the MIT License. The
ones Kirkshell uses are in this repository, in
[`quickshell/common/lineicons.js`](quickshell/common/lineicons.js), with both
licenses. Kirkshell draws the lines of small ones a little thicker and of big
ones thinner, and changes Lucide's signal, sound and battery icons to show how
much there is. The icons for restoring a window and for the keyboard's light
are its own, in the same style.

Kirkshell also uses:

- [Kirkus](https://github.com/goseahawk/kirkus): the style, the colors, the
  wallpaper and the bird. For light mode, Kirkshell makes a copy of the
  wallpaper in lighter colors on your computer.
- [Breeze](https://invent.kde.org/frameworks/breeze-icons), by KDE, under the
  GNU LGPL: the line icons in apps, and the icons that Conflux doesn't have.
- [Google Sans](https://fonts.google.com/specimen/Google+Sans) and
  [DM Sans](https://fonts.google.com/specimen/DM+Sans), under the SIL Open
  Font License: the fonts.
- [Hyprland](https://hypr.land), with the title bars of
  [hyprland-plugins](https://github.com/hyprwm/hyprland-plugins), and
  [Quickshell](https://quickshell.org): what Kirkshell is built on.
