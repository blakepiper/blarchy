<div align="center">
  <img src="./logo.svg" alt="Blarchy" width="700" style="display: block; max-width: 100%; height: auto;">
</div>

# Blarchy

Blarchy configures a fresh Arch Linux installation with Hyprland,
Quickshell, Wofi, Ghostty, and a small set of desktop applications. It does not
install Arch, partition disks, or configure a bootloader.

## Install

Install Arch with `archinstall` using a base profile without a desktop. Create
a regular user with sudo access, configure networking, reboot, and log in at
the TTY. Then clone this repository and run the installer as that user:

```bash
sudo pacman -Syu --needed git
git clone https://github.com/blakepiper/blarchy.git ~/blarchy
cd ~/blarchy
./install.sh
```

The installer updates Arch, installs official packages from
[`install/packages`](install/packages), resolves hardware-specific drivers,
installs the small AUR set in [`install/packages-aur`](install/packages-aur),
and configures system and user defaults. Reboot to reach the SDDM login
screen. Sign in with your Linux username and password to start Hyprland.
Exiting Hyprland returns to SDDM. Other TTYs remain available for recovery.

Run `./install.sh` again to retry a failed installation. The installer fills
missing defaults under `~/.config` and `~/.local/share`. It refreshes files
that still match their last installed checksum. For older installations,
it recognizes known previous defaults and adopts files matching the current
defaults. Local edits, unknown versions and symlinks are preserved.
Helpers in `~/.local/bin` are managed and replaced on each install.
The installer targets fresh Arch systems, not desktop conversions.

## Packages and updates

Official Arch packages are installed and updated with pacman. Codex is
installed from the official repositories, as is `ttf-jetbrains-mono-nerd`,
the default desktop and terminal font. Torn Paper uses Nimbus Mono PS from
`gsfonts`. The AUR list contains only `blesh-git`;
yay is bootstrapped to manage it.

```bash
sudo pacman -Syu
yay -Syu
```

No package versions are pinned, and there is no repository self-updater.

## Desktop

| Role | Program |
| --- | --- |
| Login | SDDM with the Glass Qt 6 profile picker |
| Pointer | Capitaine cursors |
| Compositor | Hyprland |
| Bar and controls | Quickshell |
| Application launcher | Quickshell |
| Quick action menus | Wofi |
| File manager | Nautilus (Super + F) |
| Settings | Quickshell |
| Notifications | mako |
| Terminal | Ghostty |
| Shell prompt | Starship in Ghostty, plain Bash on the Linux console |
| Lock and idle | hyprlock and hypridle |
| Wallpaper | awww with a per-theme default or custom image |
| Editor | Neovim with LazyVim |
| System information | fastfetch |

The Ghostty defaults are in [`config/ghostty/config`](config/ghostty/config).
New Ghostty windows, tabs, and splits start in your home directory.
The Starship prompt is configured in [`config/starship.toml`](config/starship.toml).
Ghostty synchronizes prompt redraws after ble.sh loads. The Linux console keeps plain Bash.

[btop](config/btop/themes/liquid-glass.theme) and [Neovim](config/nvim/init.lua)
share the Liquid Glass palette and let Ghostty’s blurred background show through.
Neovim uses a transparent Tokyo Night theme and opens the `blarchy` dashboard
when launched without a file. The first launch needs internet access to install
lazy.nvim, LazyVim, and its plugins.

The bar, launcher, and Desktop Settings share a [Quickshell theme](config/quickshell/Theme.qml).
Settings, the launcher and [Nautilus](config/gtk-4.0/gtk.css) match Ghostty’s
36% background opacity and glass preset. Nautilus adds a darker sidebar and
a subtle header tint. The [Frost icon theme](etc/icons/Frost) uses translucent
silver folders. Switching to Osaka Jade selects green folders, and Torn Paper
selects kraft paper folders. Nord uses frost blue folders, and macOS uses
blue gradient folders. All five inherit other icons from Adwaita. The
installer preserves existing GTK styles.

Right-click a launcher result for app actions or to copy its command or ID.
Press **Super + Space** to search installed applications by name,
keyword, or desktop ID. Use the arrow keys and Enter to launch, or Escape to dismiss.
**Super + S** opens a single Quickshell Settings window. It uses the
[Python settings backend](config/hypr/desktop-settings), adapted from
[Blix](https://github.com/blakepiper/blix/tree/main/packaging/blix-settings).
The About page and bar share one sensor stream that stops when the last view closes.

Open **Settings → Time Zone** with Super+S, search for a city or region,
choose a time zone, and click **Apply**. This changes the system time zone
for all users and may prompt for authentication.

HyprGlass materials are optional. Build the plugin for the installed Hyprland
version and set `HYPRGLASS_PLUGIN` to its absolute library path before starting
Hyprland to enable the configured glass presets. The regular layer blur and
opacity rules work without the plugin.

Super+Enter brings a prepared Ghostty window to the active workspace and
starts its replacement on the hidden `special:ready-terminal` workspace.
The waiting Bash session loads ble.sh, Starship, shell settings and history
before you press the shortcut. Each prepared window runs in its own Ghostty
process, which exits when its last window closes. If you press the shortcut
again while the replacement starts, the packaged Ghostty service handles
the request. Nautilus uses its desktop new-window action with a command-line
fallback.

A low-priority service also asks Linux to cache application
files for Ghostty, Nautilus, Firefox, Chromium and Wofi when at least 2 GiB of memory
is available. It exits immediately after issuing the requests. Linux can
reclaim the pages, and both browsers stay closed until launched.

The three web shortcuts open Chromium app windows without tabs or an address
bar. They share a Chromium profile and can reuse a running Chromium process.
Chromium installs uBlock Origin Lite and Enhancer for YouTube in every profile.
The installer enables automatic theater mode in the default profile if Enhancer
has no saved settings.
Firefox remains the default browser. Sign in separately in Chromium.

At widths of 1280 CSS pixels and up, X gives the space between its sidebars
to posts and scales up post text. The CSS-only extension applies to x.com in
Chromium tabs and app windows. Setup seeds `~/.config/chromium-flags.conf`
only when missing. Fully quit Chromium and reopen it to load the extension.

## Keyboard controls

| Shortcut | Action |
| --- | --- |
| Super + T | Hide the top bar and remove window gaps on all monitors. Press again to restore both. |
| Super + O | Set windows, the launcher, and the top bar to full opacity. Press again to restore their usual transparency. |
| Super + Enter | Ghostty |
| Super + Space | Application launcher |
| Super + D | Theme carousel |
| Super + Shift + Space | Lock display, sign out, TTY, suspend, reboot, or shut down |
| Super + S | Display, themes, wallpaper, audio, network, Bluetooth, power, input, and shortcut settings |
| Super + W | Wallpaper carousel |
| Super + F / Super + B | Nautilus / Firefox |
| Super + Y | YouTube web app |
| Super + X | X web app |
| Super + C | ChatGPT web app |
| Super + Q | Close window |
| Super + Shift + Q | Switch to TTY6 |
| Super + arrows | Focus windows |
| Super + Shift + Left/Right | Tile the focused window to the left or right of the other tiles |
| Super + Shift + Up/Down | Tile the focused window above or below the other tiles |
| Super + Ctrl + Left/Right | Focus another monitor |
| Super + 1–9, 0 | Select workspace 1–10 |
| Super + Shift + 1–9, 0 | Move focused window to workspace 1–10 |
| Super + L | Lock the display with hyprlock |
| Super + Shift + S / Print | Select screenshot / capture all displays |
| Super + = / − | Grow / shrink the focused window within the layout |
| Super + Shift + = / − | Zoom in / out in apps supporting Ctrl + = / − |
| Super + N | Cycle night-light strength |

The rightmost power icon opens the same actions as Super + Shift + Space.
Actions run immediately. **Sign out** returns to SDDM. **TTY** keeps the
desktop running and switches to the dedicated text login on TTY6 only
when `getty@tty6.service` is active. On existing installations, enable it
with `sudo systemctl enable --now getty@tty6.service`. Return with Ctrl + Alt
+ F1 if the desktop is on TTY1. Suspend waits for the screen lock before
putting the computer to sleep.

After 10 minutes of inactivity, Hyprlock locks the session and displays
classic CMatrix rain. Move the mouse or press a key to return to the clock
and type your password. Super + L locks immediately without the animation.
CMatrix continues without turning off the display while the laptop is awake.
In Settings → Power → CMatrix screensaver, choose 10 minutes (default),
30 minutes, 1 hour, or Never. Never disables automatic idle locking.

Use the unshifted +/= key for growth. Keypad + and − also work.
A single tiled window already fills its workspace.

In Hyprland, left Alt acts as Super and left Super acts as Alt on every
keyboard. Right-side modifiers are unchanged.

## Displays and dock behavior

Open **Super + S → Display** and choose **Extend from here** to place enabled screens
side by side, starting with the main display. **Mirror from here** duplicates the main
display. Apply and keep changes within 15 seconds to save them across reloads
and dock reconnects. **Use only this display** remembers a docked preference.
When the external screen disappears, the laptop display comes back on.
Display settings include resolution, refresh rate, rotation and scale.
Restore defaults returns control to Hyprland.

By default, the laptop mirrors the first external display at 8-bit depth.
The external display uses Hyprland’s highest refresh mode, which may reduce
resolution. Settings shows the maximum advertised rate for each resolution.
**Fastest** selects the highest rate available on the current connection.
Settings matches a reconnected display by its reported description, including
the serial when available. Identical displays without serial numbers may need
manual arrangement after changing ports. Software cursors prevent leftover
hardware pointer images during dock changes.
`displays` reports active outputs in Hyprland or DRM connectors from a TTY.

Press **Super + D** or open **Super + S → Themes** to choose a
[desktop theme](docs/THEMES.md). Use Left and Right or scroll to browse,
Enter to apply, and Escape to cancel. The check mark identifies the active
theme. Liquid Glass ships with the aerial sunset wallpaper.

**[Windows 7 Aero](themes/windows-7/preview.jpg)** moves the taskbar to the
bottom and floats windows on one desktop per monitor. Click the Arch orb or press Super + Space to search applications,
open personal folders or reach the Control Panel and power menu.

**[macOS](themes/macos/preview.jpg)** pairs a mountain landscape with a
translucent menu bar and a floating dock. Click the Apple symbol for system
and session actions. File, Edit and View adapt to Files, Ghostty and supported browsers.
Go opens common folders, and Window focuses an open window. Move across
the menu headings to switch menus. Right-click a dock icon to open the app
or focus one of its windows. The windows share Liquid Glass materials and the Super + O toggle.
Click the speaker to select an audio output, the battery to change energy
mode, or Bluetooth and Wi-Fi to manage connections. The magnifier opens
search. In Control Center, click a Wi-Fi, Bluetooth or sound icon to toggle
it, or click its label for details. Scroll over the speaker for volume or
Control Center for brightness. Click the date to browse months and
**Today** to return to the current month. Dock icons
focus an open window or launch the app. ChatGPT, X and YouTube use the
same Chromium app windows as Super + C, Super + X and Super + Y. A dot marks running apps. The Trash shortcut
opens the folder. The dock hides with the bar.

**[Nord](themes/nord/preview.jpg)** pairs the City View wallpaper with a
blue-gray bar, square window borders and the standard Fastfetch layout.

Bold workspace numbers indicate open windows in every theme. Nord,
Osaka Jade and macOS mark the active workspace with a filled square when occupied
and an outlined square when empty. On these themes, click the
battery icon to see charge, estimated time and available power profiles.
The icon appears only on systems with a battery.

**[Osaka Jade](themes/osaka-jade/preview.jpg)** pairs a green cityscape with
jade window borders and a full-width dark green bar. A cream square marks
the active workspace. Click the Arch logo to open the launcher. Click the
sun, speaker or Wi-Fi icon for quick controls. Scroll over the sun or
speaker to adjust brightness or volume. Click the clock to open the calendar.
Use the arrows to browse months or click the month heading to return to today.

**[Torn Paper](themes/torn-paper/preview.jpg)** uses a cream desktop, olive
frames and a full-width bar. Brackets mark the active workspace. The bar
shows CPU usage, memory in MiB, battery when present, brightness, volume,
and local date and time (HHMM). Click **b** for charge and power profiles,
**br** for brightness and night light, or **v** for volume and mute. Scroll
over brightness or volume to adjust it directly. The tape at the left opens the launcher and the right opens session
controls. **Super + O** makes the terminal, bar, launcher, settings and
inactive windows solid. Press again to restore the subtle transparency.

Each theme remembers the wallpaper you choose. **Reset to theme wallpaper**
restores its bundled image. Ghostty reloads open and prepared terminals when
the theme changes. Firefox follows the desktop with its System theme and
Automatic website appearance. Existing profile styles take precedence.
Restart Firefox to load the matching toolbar stylesheet. The login screen updates on the
next sign-in.

Press **Super + W** to browse a carousel of images from Pictures. Use Left and Right
to move, Enter to apply, or Escape to cancel. Private previews are cached under
`$XDG_CACHE_HOME/desktop-wallpaper/cards` and loaded before opening. Selecting
an image triggers a one-second diagonal wave. The carousel adapts the
[43PR wallpaper strip](https://github.com/43PR/dotfiles/tree/3a57363/.config/quickshell/modules/wallpapers).

Open **Super + S → Wallpaper** to preview pictures or browse another folder.
Click a thumbnail, then use Left and Right to compare images. Enter or
**Apply wallpaper** copies the chosen image into the settings directory
and fills all displays. The full-resolution image stays in the settings
directory. A private copy in the user cache is sized for the connected
displays and refreshed after resolution changes. A separate user service
generates a blurred color preview of the install user's
wallpaper on the next login screen. This preview is visible before login and
stored in `/var/lib/desktop-background/blur.png`. The greeter needs no access
to your home directory. Hyprlock blurs your selected wallpaper directly,
so open windows stay out of the lock screen background.

The older XRandR-only dock workarounds are not installed into this Wayland
session. They depended on XRandR mode setting and do not apply to Hyprland.

## Hardware and system setup

[`install/hardware.sh`](install/hardware.sh) detects CPU, GPU, laptop, Bluetooth,
virtual-machine, fingerprint-reader, and display information. It adds only the
matching firmware, graphics drivers, guest tools, Bluetooth tools, and laptop
power packages. It does not write under `/boot` or alter disk layout.

System integration is in [`install/system.sh`](install/system.sh); per-user
defaults and helper installation are in [`install/user.sh`](install/user.sh).
Desktop helpers in `bin/` are copied to `~/.local/bin` and referenced by their
full path from the compositor configuration.

## Verification

Run the offline smoke checks with:

```bash
./test/smoke
```

Graphical acceptance requires a disposable Arch VM installed through the
current `./install.sh`.
