# Desktop themes

Liquid Glass uses the checked-in files under `config/`. The installer also
stores a clean copy of each themeable file in
`~/.local/share/desktop-themes/liquid-glass/config/`. This keeps one source
of truth for the default desktop. The theme picker reads the installed
catalog, so the checkout can be removed after installation.

## Windows 7 Aero

The bundled wallpaper is tibetanclouds.jpg converted to PNG. The Arch orb
opens Start. The account picture uses `~/.config/desktop-settings/start-avatar.jpg`
when available and falls back to the Adwaita avatar.
ChatGPT, X and YouTube use the same Chromium app commands as
their keyboard shortcuts and share the macOS theme’s dock icons. The
taskbar and two-column Start menu use Quickshell. AeroFolders adapts the
Nord folder drawings with gold gradients. The btop palette adapts the
[Osaka Jade configuration](../themes/windows-7/LICENSE-btop).

Aero uses a local adaptation of [Hyprbars](https://github.com/hyprwm/hyprland-plugins/tree/d2427d4d15b36df40468f5a58bbd67cdba19835d/hyprbars)
under its [BSD license](../install/aero-bars/LICENSE). The installer builds it
against the installed Hyprland headers. After a compositor ABI change, rerun
the installer to rebuild it. Only Aero loads the decoration plugin. Drag the
caption to move a window, double-click to maximize or restore, and drag the
border to resize. Release a title bar at the left or right edge for a half
screen, in a corner for a quarter, or at the top to maximize. Each app has
one taskbar button. For one window, click to focus, minimize or restore it.
For several windows, hover or click to see previews. Click a preview to
restore or focus that window, or use its minus button to minimize it.
Scroll through long groups. Right-click the app button to cycle through
its windows. The narrow glass
strip beside the clock hides and restores the desktop’s windows.

When leaving Aero, the compositor moves windows back to their saved workspace
numbers and retiles windows that Aero floated. Native floating dialogs keep
their floating state. The previous split tree and proportions are not saved.

## macOS

The menu bar and dock take inspiration from
[Lickintosh](https://github.com/kelian-4/lickintosh). The wallpaper is
[Daniel Leone’s mountain photograph](https://github.com/kelian-4/lickintosh/blob/ed0076965f241b7ac398f2e52c498eb23b391c6e/src/assets/wallpapers/daniel-leone.jpg)
converted to PNG. The [upstream license](../themes/macos/LICENSE) is
included. The icons are a subset of Vince Liuice’s
[MacTahoe icon theme](https://github.com/vinceliuice/MacTahoe-icon-theme/tree/839848b9a8a38a92a6936e30c4abe35cc6f2546d)
under [GPLv3](../themes/macos/icons/COPYING). Dock artwork lives in
`themes/macos/icons/` and folder icons in `etc/icons/Coastal/`. The btop
palette adapts the [Osaka Jade configuration](../themes/macos/LICENSE-btop).

The theme uses the existing Quickshell launcher, settings and device controls.
File, Edit and View use app-specific shortcuts for Files, Ghostty and
browsers. Ghostty Settings opens the installed config in Neovim.
Other apps get desktop and window actions. These menus do not
import arbitrary application menus. The dock, hover
magnification and running indicators live in the theme’s Bar.qml. GTK
window controls depend on application support for client-side decorations.

## Nord

[Nord in the gallery](https://omarchy.gallery/themes/nord) supplied the
reference. The [City View wallpaper](https://github.com/basecamp/omarchy/blob/v4.0.2/themes/nord/backgrounds/1-city-view.png)
and [palette](https://github.com/basecamp/omarchy/blob/v4.0.2/themes/nord/colors.toml)
come from [Omarchy 4.0.2](../themes/nord/LICENSE). The btop configuration
adapts [Osaka Jade](../themes/nord/LICENSE-btop) to Nord colors.

## Osaka Jade

Adapted from [Justin Lowry’s Osaka Jade](https://github.com/Justikun/omarchy-osaka-jade-theme)
under the [MIT license](../themes/osaka-jade/LICENSE). The wallpaper is
`osaka-jade-bg.jpg` converted to PNG. The terminal and btop palettes come
from the same theme.

## Torn Paper

The design follows [NyxWX’s desktop](https://www.reddit.com/r/unixporn/comments/1yx2xfd/).
The bundled wallpaper is an AI reconstruction from the supplied screenshot.
It fills in areas covered by the original windows. The application stack
and login workflow are shared with Liquid Glass.

## Adding a theme

1. Create `themes/<id>/` with a lowercase identifier starting with a letter.
   Digits and hyphens are allowed. Start with the Liquid Glass
   [manifest](../themes/liquid-glass/theme.json). Set the display name,
   one to eight RGB swatches and the complete GNOME interface defaults.
   Install required fonts, cursors and icon sets through the package manifests
   or system installation. The picker never installs dependencies.
2. Include a full-resolution `wallpaper.png` and a clean desktop screenshot
   as `preview.jpg` (16∶10). Keep private information out of both images.
   For artwork with important edges, set `wallpaperFill` in the manifest to
   six RGB hex digits. The desktop fits that image inside each output with
   matching padding. Other wallpapers use the normal crop.
3. Mirror the paths you want to change under `themes/<id>/config/`.
   [FILES](../config/hypr/desktop-settings/themes.py) lists the supported
   destinations. Missing files inherit Liquid Glass, including when switching
   directly between two other themes. Extend that list for new surfaces.
   Theme sources may include executable Lua and QML. Review them as code.
4. For a different greeter, add `themes/<id>/sddm/Main.qml` and any sibling QML
   components. The system installer copies them into SDDM's root-owned
   directory. Only the identifier and blurred preview are published by the
   desktop owner. Retain password authentication and the packaged session.
5. Run `./test/smoke`, then test a fresh install, theme changes in both
   directions, Super + O, custom wallpapers, lock, logout and login in a
   disposable Arch VM. Check both docked and single-screen layouts.

## Theme checklist

Review each item against the reference at actual display scale. Check
[FILES](../config/hypr/desktop-settings/themes.py) for the current paths.
Reuse shared components when they already match. Check inherited colors
after switching from a different theme. Include a Fastfetch config for each
theme so the smoke test can verify its system information.

- [ ] **Catalog** — name, swatches, full-resolution wallpaper, crop or fill,
  16∶10 desktop preview, source credits and licenses. Show the complete
  top bar or bottom taskbar over the default wallpaper in every Super + D preview. Refresh
  the preview after changes to the bar or wallpaper.
- [ ] **Interface** — light or dark preference, GTK theme, icon set, cursor
  and size, interface, document and monospace fonts in `theme.json`.
- [ ] **Hyprland** — focused and inactive borders, gaps, corners, shadow,
  blur, animations, opacity and Super + O behavior.
- [ ] **Quickshell** — text, surfaces, contrast, selection, hover, focus,
  disabled and warning states, typography, spacing, corners and motion.
  Inspect Settings and both theme and wallpaper pickers.
- [ ] **Bar** — Arch logo, workspace indicators, clock and calendar, status
  indicators for workspaces with open windows, icons and their active, muted, disconnected and unavailable states.
  Check narrow screens, multiple monitors, hiding and showing the bar.
- [ ] **Controls** — brightness, night light, volume, mute, Wi-Fi, Bluetooth,
  battery, power profiles, system and session menus where present. Check
  click, scroll, keyboard focus, password prompts and dismissal.
- [ ] **Launchers and notifications** — Quickshell launcher, Wofi, mako
  normal and critical notifications, selection and input contrast.
- [ ] **Terminal** — Ghostty background, opacity, foreground, cursor,
  selection and all 16 ANSI colors. Check tmux panes and status, Starship
  prompt and Git states, btop graphs and Neovim highlighting and dashboard.
- [ ] **Fastfetch** — logo, title, keys and values. Run `fastfetch` in
  Ghostty and check readability and the system information modules.
- [ ] **Applications** — GTK 3 and 4 settings, Nautilus CSS, Firefox
  toolbar, fields and tabs, imv background and existing bindings. Match the
  manifest’s `icon-theme` to `etc/icons/<name>/index.theme` and any explicit
  GTK icon settings. Include the Frost folder names under `scalable/places/`
  and check the icons in an open Files window across theme changes.
- [ ] **Lock and login** — hyprlock wallpaper, time, authentication and
  error colors, cmatrix overlay, SDDM background and greeter.
- [ ] **Verification** — run `./test/smoke` and the VM checks above. Verify
  switching in both directions, local edits, wallpaper reset and restoration
  of the default appearance.

## Component contracts

- Nord, Osaka Jade and macOS use `config/quickshell/CompactBar.qml` for the shared
  layout, workspace indicators, calendar and controls. Their `Bar.qml`
  files supply the theme colors and layer namespaces.

- `quickshell/Theme.qml` supplies the shared palette, typography, metrics and
  motion. Replace `Bar.qml` for a different layout. It receives `status`,
  `barHidden` and `barOpaque` and owns its per-screen windows. A replacement
  `Launcher.qml` exposes `visible` and `opaque`. Shared IPC, device monitoring
  and both carousels live outside the replaceable bar. Keep inline QML
  component definitions in stable files like `quickshell/ControlCenter.qml`.
  Adding them to a file replaced during a switch can break live reloads
  even when the theme loads correctly at startup.
- `hypr/appearance.lua` returns a normal gaps table and a Super + O callback.
  The callback controls compositor rules and sends the resulting opacity to
  Quickshell. A solid theme may return a no-op. Keep session startup, input,
  monitor handling, safety rules and key bindings in the common config.
- `ghostty/appearance`, `tmux/appearance.conf` and `nvim/lua/appearance.lua`
  are imported by the shared application configs. Neovim expects a colorscheme
  and Lazy plugin specification. The btop theme uses a fixed filename so
  user preferences in btop.conf survive. Preserve functional bindings when
  supplying a complete application file, particularly imv and mako.
- Firefox profiles receive a link to the managed toolbar stylesheet only when
  their own userChrome.css is absent. The policy enables stylesheets by
  default. Existing preferences take precedence. Newly created profiles are
  detected at the next desktop login.

## Switching

The backend serializes theme and wallpaper changes. It remembers the active
identifier in desktop settings and the outgoing wallpaper under
`~/.config/desktop-settings/wallpapers/`. It compares managed files with
their recorded hashes, skips local edits and links, and restores the prior
files and interface settings if a live switch fails. Editing a managed file
locally opts it out of future switches until restored to a managed version.

Quickshell reloads through IPC. Hyprland checks its own configuration.
Ghostty's background service and independent terminal processes receive
the configuration reload signal, including the hidden prepared terminal.
Wallpaper, notifications and tmux refresh independently. Some applications
cache their theme until they restart. The engine leaves running applications
and their work open.
