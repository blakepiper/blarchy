"""JSON bridge for the desktop settings window."""
import json
import shutil
from pathlib import Path
import sys
import tempfile
from urllib.parse import unquote, urlsplit

import background
import core
import hyprland


def set_wallpaper(uri):
  import gi
  gi.require_version("GdkPixbuf", "2.0")
  from gi.repository import GdkPixbuf
  url = urlsplit(uri)
  if url.scheme != "file" or url.netloc:
    raise ValueError("Choose a local image.")
  source = Path(unquote(url.path))
  original = GdkPixbuf.Pixbuf.new_from_file(str(source))
  image = original.apply_embedded_orientation()
  target = core.config_root() / "wallpaper.png"
  target.parent.mkdir(parents=True, exist_ok=True)
  with tempfile.TemporaryDirectory(dir=target.parent) as directory:
    temporary = Path(directory) / "image.png"
    # Most carousel images are already PNGs. Avoid recompressing those pixels.
    with source.open("rb") as stream:
      png = stream.read(8) == b"\x89PNG\r\n\x1a\n"
    if png and original.get_option("orientation") in (None, "1"):
      shutil.copyfile(source, temporary)
    else:
      image.savev(str(temporary), "png", ["compression"], ["1"])
    temporary.replace(target)
  try:
    background.display_copy(target, image)
  except (core.SettingsError, OSError, ValueError) as error:
    print(f"Could not cache wallpaper: {error}", file=sys.stderr)
  core.command("systemctl", "--user", "reload-or-restart", "desktop-wallpaper.service")


def read_page(page, *args):
  if page == "wallpaper":
    if args:
      set_wallpaper(args[0])
    target = core.config_root() / "wallpaper.png"
    return target.as_uri() if target.is_file() else ""
  if page == "power":
    import idle
    if args:
      idle.set_autolock(int(args[0]))
    return dict(idle.autolock_state(), delays=list(idle.LOCK_DELAYS.items()))
  if page == "audio":
    if args:
      kind, name = args
      if kind not in ("sink", "source"):
        raise ValueError("Unknown audio device type.")
      core.command("pactl", "set-default-" + kind, name)
    return core.audio_state()
  if page == "network":
    if args:
      core.command("nmcli", "radio", "wifi", args[0])
    return dict(enabled=core.command("nmcli", "radio", "wifi").strip() == "enabled",
                status=core.command("nmcli", "-f", "DEVICE,STATE,CONNECTION", "device").strip())
  if page == "bluetooth":
    if args:
      core.command("bluetoothctl", "power", args[0])
    status = core.command("bluetoothctl", "show")
    enabled = "Powered: yes" in status
    return dict(enabled=enabled, status="Bluetooth is on" if enabled else "Bluetooth is off")
  if page == "display":
    return hyprland.outputs()
  if page == "shortcuts":
    return hyprland.shortcut_reference()
  if page == "input":
    if args:
      hyprland.save_keyboard(dict(delay=int(args[0]), rate=int(args[1])))
    return hyprland.keyboard_state()
  if page == "timezone":
    if args:
      core.command("timedatectl", "set-timezone", args[0], timeout=120)
    return dict(current=core.command("timedatectl", "show", "--property=Timezone", "--value").strip(),
                zones=core.command("timedatectl", "list-timezones").splitlines())
  raise ValueError("Unknown settings page")


if __name__ == "__main__":
  try:
    print(json.dumps(read_page(*sys.argv[1:])))
  except Exception as error:
    sys.exit(str(error))
