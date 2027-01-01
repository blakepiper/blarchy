"""Keep desktop copies private. Publish only a small blurred login preview."""
import filecmp
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

import core


def publish(source, directory=Path("/var/lib/desktop-background")):
  if not directory.is_dir() or directory.stat().st_uid != os.getuid():
    return
  preview = directory / "blur.png"
  if not source.is_file():
    preview.unlink(missing_ok=True)
    return
  if preview.is_file() and preview.stat().st_mtime_ns >= max(
      source.stat().st_mtime_ns, Path(__file__).stat().st_mtime_ns):
    return
  # Reuse a matching private copy when available. The login service may
  # also run independently of a compositor, so retain the original fallback.
  try:
    target, _, _ = cache_target(source)
    if target.is_file():
      source = target
  except (core.SettingsError, ValueError, OSError):
    pass
  with tempfile.TemporaryDirectory(dir=directory) as folder:
    temporary = Path(folder) / "preview.png"
    # Blur once at wallpaper change time, before publishing any pixels.
    subprocess.run([
      "magick", str(source), "-thumbnail", "384x384>", "-blur", "0x4",
      "-colorspace", "sRGB", "-strip", "-depth", "8", str(temporary),
    ], check=True, timeout=30)
    temporary.chmod(0o644)
    temporary.replace(preview)


def screen_size():
  monitors = json.loads(core.command("hyprctl", "-j", "monitors"))
  sizes = [(m["height"], m["width"]) if m["transform"] % 2 else (m["width"], m["height"])
           for m in monitors if m["width"] > 0 and m["height"] > 0]
  return max(w for w, h in sizes), max(h for w, h in sizes)


def cache_dir():
  return Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "desktop-wallpaper"


def cache_target(source):
  directory = cache_dir()
  directory.mkdir(mode=0o700, parents=True, exist_ok=True)
  width, height = screen_size()
  stat = source.stat()
  target = directory / f"{stat.st_ino}-{stat.st_mtime_ns}-{width}x{height}.png"
  return target, width, height


def display_copy(source, image=None):
  """Keep one size, preserving enough pixels to fill every output without stretching."""
  target, width, height = cache_target(source)
  directory = target.parent
  if target.is_file():
    return target
  import gi
  gi.require_version("GdkPixbuf", "2.0")
  from gi.repository import GdkPixbuf
  if image is None:
    image = GdkPixbuf.Pixbuf.new_from_file(str(source))
  w, h = image.get_width(), image.get_height()
  ratio = max(width / w, height / h)
  if ratio >= 1:
    return source
  scaled = image.scale_simple(round(w * ratio), round(h * ratio), GdkPixbuf.InterpType.HYPER)
  with tempfile.TemporaryDirectory(dir=directory) as folder:
    temporary = Path(folder) / "display.png"
    scaled.savev(str(temporary), "png", ["compression"], ["1"])
    temporary.replace(target)
  for old in directory.glob("*-*-*x*.png"):
    if old != target:
      old.unlink(missing_ok=True)
  return target


def placement(source):
  # Match the actual wallpaper, including during a switch before settings commit.
  # Leave arbitrary user images on the usual edge-to-edge crop.
  import themes
  for default in themes.catalog().glob("*/wallpaper.png"):
    try:
      if filecmp.cmp(default, source, shallow=False):
        fill = core.load_json(default.with_name("theme.json")).get("wallpaperFill")
        if isinstance(fill, str) and re.fullmatch("[a-fA-F0-9]{6}", fill):
          return ["--resize", "fit", "--fill-color", fill]
    except (OSError, core.SettingsError):
      continue
  return ["--resize", "crop"]


def show(source, animate=False):
  if not source.is_file():
    core.command("awww", "clear", "1a1b26")
    return
  try:
    target = display_copy(source)
  except Exception as error:
    print(f"Using original wallpaper: {error}", file=sys.stderr)
    target = source
  transition = ["-t", "wave", "--transition-duration", "1", "--transition-fps", "60"] if animate else ["-t", "none"]
  core.command("awww", "img", target, *placement(source), *transition)


def refresh(source):
  # ExecStartPost may run before the daemon has registered its outputs.
  deadline = time.monotonic() + 5
  while time.monotonic() < deadline:
    try:
      outputs = core.command("awww", "query").strip()
    except core.SettingsError:
      outputs = ""
    if outputs:
      show(source)
      return
    time.sleep(0.1)
  raise core.SettingsError("Could not restore wallpaper on the active displays.")


if __name__ == "__main__":
  source = core.config_root() / "wallpaper.png"
  if "--apply" in sys.argv:
    show(source, animate=True)
    core.command("systemctl", "--user", "--no-block", "restart", "desktop-preview.service")
  elif "--refresh" in sys.argv:
    refresh(source)
  else:
    publish(source)
