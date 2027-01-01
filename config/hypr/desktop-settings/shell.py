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
import themes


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
  if page == "themes":
    if args:
      if args[0] == "--reset":
        with core.lock_file(core.config_root() / ".theme.lock"):
          set_wallpaper((themes.catalog() / themes.active() / "wallpaper.png").as_uri())
      else:
        raise ValueError("Unknown theme action")
    return themes.choices()
  if page == "wallpaper":
    if args:
      with core.lock_file(core.config_root() / ".theme.lock"):
        set_wallpaper(args[0])
    target = core.config_root() / "wallpaper.png"
    return target.as_uri() if target.is_file() else ""
  if page == "power":
    import idle
    if args:
      idle.set_autolock(int(args[0]))
    return dict(idle.autolock_state(), batteries=core.batteries(), delays=list(idle.LOCK_DELAYS.items()))
  if page == "audio":
    if args:
      kind, name, *action = args
      if kind not in ("sink", "source"):
        raise ValueError("Unknown audio device type.")
      if not action:
        core.command("pactl", "set-default-" + kind, name)
      elif action == ["test"] and kind == "sink":
        core.play_test_sound(name)
    return core.audio_state()
  if page == "about":
    return core.system_info()
  if page == "display":
    return hyprland.display_state(backlight=False)["outputs"]
  if page == "shortcuts":
    return hyprland.shortcut_reference()
  if page == "input":
    if args and args[0] == "pointer":
      hyprland.save_input({"key": args[1]}, json.loads(args[2]), restore=len(args) > 3)
    elif args and args[0] == "restore":
      hyprland.save_keyboard({}, restore=True)
    elif args:
      hyprland.save_keyboard(dict(delay=int(args[0]), rate=int(args[1])))
    return hyprland.input_state()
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
