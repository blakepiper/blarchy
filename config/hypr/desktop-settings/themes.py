"""Installed desktop themes. Only known presentation files may be switched."""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import signal
import sys
import tempfile
import time

import core

DEFAULT = "liquid-glass"
PUBLIC = Path("/var/lib/desktop-background")
SCHEMA = "org.gnome.desktop.interface"
FILES = (
  "hypr/appearance.lua", "hypr/hyprlock.conf", "hypr/cmatrix/lock.conf",
  "ghostty/appearance", "gtk-3.0/settings.ini", "gtk-4.0/settings.ini", "gtk-4.0/gtk.css",
  "nvim/lua/appearance.lua", "tmux/appearance.conf", "starship.toml",
  "btop/themes/liquid-glass.theme", "mako/config", "wofi/style.css", "imv/config",
  "fastfetch/config.jsonc", "firefox/userChrome.css",
  "quickshell/Theme.qml", "quickshell/Bar.qml", "quickshell/Launcher.qml",
  "quickshell/SystemMenu.qml", "quickshell/SessionMenu.qml", "quickshell/StatusButton.qml",
  "quickshell/VolumeMenu.qml", "quickshell/BatteryMenu.qml", "quickshell/BrightnessMenu.qml",
  "quickshell/WorkspaceBar.qml", "quickshell/ClockBar.qml", "quickshell/ControlsBar.qml",
)
KEYS = {"color-scheme", "gtk-theme", "icon-theme", "font-name", "document-font-name",
        "monospace-font-name", "cursor-theme", "cursor-size"}


def catalog():
  return Path.home() / ".local/share/desktop-themes"


def valid_id(name):
  return isinstance(name, str) and re.fullmatch("[a-z][a-z0-9-]*", name) is not None


def active():
  name = core.Preferences().read().get("theme", DEFAULT)
  return name if valid_id(name) else DEFAULT


def describe(name):
  if not valid_id(name):
    raise ValueError("Invalid theme identifier")
  folder = catalog() / name
  data = core.load_json(folder / "theme.json")
  palette = data.get("palette")
  interface = data.get("interface")
  if (not isinstance(data.get("name"), str) or not data["name"].strip()
      or not isinstance(palette, list) or not 1 <= len(palette) <= 8
      or not all(re.fullmatch("#[a-fA-F0-9]{6}", str(c)) for c in palette)
      or not isinstance(interface, dict) or interface.keys() != KEYS
      or not all(isinstance(v, int if k == "cursor-size" else str) for k, v in interface.items())):
    raise ValueError(f"Invalid theme manifest for {name}")
  for asset, magic in (("preview.jpg", b"\xff\xd8"), ("wallpaper.png", b"\x89PNG\r\n\x1a\n")):
    with (folder / asset).open("rb") as stream:
      valid = stream.read(len(magic)) == magic
    if not valid:
      raise ValueError(f"Invalid {asset} for {name}")
  return dict(id=name, name=data["name"], palette=palette, interface=interface,
              preview=(folder / "preview.jpg").as_uri())


def choices():
  selected = active()
  items = []
  for folder in sorted(catalog().iterdir()):
    try:
      items.append(dict(describe(folder.name), active=folder.name == selected))
    except (OSError, ValueError, core.SettingsError) as error:
      print(error, file=sys.stderr)
  return items


def seed_firefox():
  css = core.config_home() / "firefox/userChrome.css"
  if not css.is_file():
    return
  for root in (core.config_home() / "mozilla/firefox", Path.home() / ".mozilla/firefox"):
    for prefs in root.glob("*/prefs.js"):
      chrome = prefs.parent / "chrome"
      target = chrome / "userChrome.css"
      if chrome.is_symlink() or prefs.parent.is_symlink() or target.exists() or target.is_symlink():
        continue
      chrome.mkdir(exist_ok=True)
      target.symlink_to(css)


def publish(name):
  if PUBLIC.is_dir() and PUBLIC.stat().st_uid == os.getuid():
    target = PUBLIC / "theme.ini"
    core.atomic_write(target, f"[General]\ntheme={name}\n")
    target.chmod(0o644)


def digest(content):
  return hashlib.sha256(content.encode()).hexdigest()


def changes(name):
  # Compare against the last applied version, even after a package refresh.
  state = core.config_root() / "theme-files.json"
  known = core.load_json(state)
  updated = {}
  writes = {}
  for relative in FILES:
    base = catalog() / DEFAULT / "config" / relative
    source = catalog() / name / "config" / relative
    text = (source if source.exists() else base).read_text()
    if not text.strip():
      raise ValueError(f"Empty theme file: {relative}")
    path = core.config_home() / relative
    if any(part.is_symlink() for part in (path, *path.parents)):
      continue
    if path.exists():
      current = path.read_text()
      if current != text and digest(current) != known.get(relative) and current != base.read_text():
        continue  # Locally edited or previously unmanaged.
      if current != text:
        writes[path] = text
    else:
      writes[path] = text
    updated[relative] = digest(text)
  writes[state] = json.dumps(updated, indent=2) + "\n"
  return writes


def copy_wallpaper(source, target):
  target.parent.mkdir(parents=True, exist_ok=True)
  with tempfile.TemporaryDirectory(dir=target.parent) as directory:
    temporary = Path(directory) / "image.png"
    shutil.copyfile(source, temporary)
    temporary.replace(target)


def ipc(target, method):
  # Qt can prepend locale warnings to the actual IPC result.
  return core.command("qs", "ipc", "call", target, method).strip().rpartition("\n")[2]


def reload_ghostty(proc_root=Path("/proc")):
  # The GTK service owns fallback windows. Preloaded windows run separately,
  # including the one waiting on the hidden ready-terminal workspace.
  try:
    clients = json.loads(core.command("hyprctl", "-j", "clients"))
    pids = {w["pid"] for w in clients if w["class"] == "com.mitchellh.ghostty"}
  except (core.SettingsError, ValueError, KeyError):
    pids = set()
  try:
    pid = core.command("systemctl", "--user", "show", "--value", "-p", "MainPID",
                       "app-com.mitchellh.ghostty.service")
    pids.add(int(pid))
  except (core.SettingsError, ValueError):
    pass
  for pid in pids:
    if pid <= 0:
      continue
    try:
      # Pin the process before checking its identity. SIGUSR2 must already
      # have a handler, otherwise a new or older client could terminate.
      fd = os.pidfd_open(pid)
      try:
        proc = proc_root / str(pid)
        if proc.stat().st_uid != os.getuid() or (proc / "exe").readlink() != Path("/usr/bin/ghostty"):
          continue
        if b"--config-default-files=false" in (proc / "cmdline").read_bytes().split(b"\0"):
          continue
        caught = re.search(r"^SigCgt:\s*(\w+)", (proc / "status").read_text(), re.M)
        if caught and int(caught[1], 16) & (1 << (signal.SIGUSR2 - 1)):
          signal.pidfd_send_signal(fd, signal.SIGUSR2)
      finally:
        os.close(fd)
    except OSError:
      continue  # Window closed during the switch.


def reload_desktop(opaque):
  # Start the wallpaper transition as soon as the new files are on disk. It
  # masks the shell and compositor reloads instead of appearing after them.
  core.command("systemctl", "--user", "reload-or-restart", "desktop-wallpaper.service")
  import hyprland
  generation = ipc("desktop", "generationId")
  ipc("desktop", "refreshTheme")
  for _ in range(60):
    time.sleep(0.1)
    try:
      current = ipc("desktop", "generationId")
    except core.SettingsError:
      continue
    if current.strip().isdigit() and current != generation:
      break
  else:
    raise core.SettingsError("Quickshell could not load this theme.")
  marker = hyprland.runtime_root() / "restore-opacity"
  try:
    if opaque:
      core.atomic_write(marker, "1")
    core.command("hyprctl", "reload")
    errors = core.command("hyprctl", "configerrors").strip()
    if errors:
      raise core.SettingsError(errors)
    # Remove the compositor's successful-reload popup. Config errors above
    # remain visible so a broken reload is still reported.
    core.command("hyprctl", "dismissnotify", "-1")
  finally:
    marker.unlink(missing_ok=True)
  reload_ghostty()
  for args in (["makoctl", "reload"],
               ["tmux", "source-file", str(core.config_home() / "tmux/appearance.conf")]):
    try:
      core.command(*args)
    except core.SettingsError:
      pass  # Optional running clients also read these files on next launch.


def apply(name, live=True):
  root = core.config_root()
  if root.is_symlink() or core.config_home().is_symlink() or (root / "wallpapers").is_symlink():
    raise core.SettingsError("Skipping linked desktop settings directory.")
  with core.lock_file(root / ".theme.lock"):
    theme = describe(name)
    previous = active()
    wallpaper = root / "wallpaper.png"
    saved = root / "wallpapers"
    writes = changes(name)
    if previous == name and wallpaper.exists() and live and writes.keys() == {root / "theme-files.json"}:
      reload_ghostty()
      return
    had_wallpaper = wallpaper.is_file()
    if wallpaper.exists() and previous != name:
      saved.mkdir(mode=0o700, exist_ok=True)
      copy_wallpaper(wallpaper, saved / f"{previous}.png")
    image = saved / f"{name}.png"
    if not image.is_file():
      image = catalog() / name / "wallpaper.png"
    old = {p: p.read_text() if p.exists() else None for p in writes}
    settings = {}
    if live:
      core.command("magick", "identify", image, catalog() / name / "preview.jpg")
      opaque = ipc("bar", "isOpaque") == "true"
      for key in theme["interface"]:
        settings[key] = core.command("gsettings", "get", SCHEMA, key).strip()
    try:
      for path, text in writes.items():
        core.atomic_write(path, text)
      if previous != name or not wallpaper.exists():
        copy_wallpaper(image, wallpaper)
      if live:
        for key, value in theme["interface"].items():
          core.command("gsettings", "set", SCHEMA, key, value)
        reload_desktop(opaque)
        publish(name)
      core.Preferences().update("theme", name)
      if live:
        try:
          ipc("desktop", "themeSwitched")
        except core.SettingsError:
          pass  # A transient shell restart must not undo a completed theme change.
    except Exception:
      for path, text in old.items():
        if text is None:
          path.unlink(missing_ok=True)
        else:
          core.atomic_write(path, text)
      if not had_wallpaper:
        wallpaper.unlink(missing_ok=True)
      elif previous != name:
        copy_wallpaper(saved / f"{previous}.png", wallpaper)
      if live:
        publish(previous)
      for key, value in settings.items():
        core.command("gsettings", "set", SCHEMA, key, value)
      if live:
        reload_desktop(opaque)
      raise


if __name__ == "__main__":
  if sys.argv[1:] == ["files"]:
    print(*FILES, sep="\n")
  elif len(sys.argv) == 3 and sys.argv[1] == "apply":
    try:
      apply(sys.argv[2])
    except Exception as error:
      core.command("notify-send", "--urgency=critical", "Could not apply desktop theme", str(error))
      sys.exit(str(error))
  elif sys.argv[1:] in (["session"], ["install"]):
    try:
      describe(active())
      selected = active()
    except (ValueError, OSError, core.SettingsError):
      selected = DEFAULT
    fallback = selected != active()
    if sys.argv[1] == "install" or fallback:
      apply(selected, live=False)
    if fallback and sys.argv[1] == "session":
      for key, value in describe(selected)["interface"].items():
        core.command("gsettings", "set", SCHEMA, key, value)
    if sys.argv[1] == "session":
      publish(selected)
    seed_firefox()
