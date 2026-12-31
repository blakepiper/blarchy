"""Keep desktop copies private. Publish only a small blurred login preview."""
import json
import os
from pathlib import Path
import signal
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


def ready_outputs(layers, pid):
  return {name for name, output in layers.items()
          for layer in output["levels"]["0"]
          if layer.get("pid") == pid and layer.get("alpha", 0) >= 1
          and layer["w"] > 0 and layer["h"] > 0}


def handoff(source, previous):
  """Run inside ExecReload so both renderers belong to the same service."""
  try:
    target = display_copy(source)
  except Exception as error:
    print(f"Using original wallpaper: {error}", file=sys.stderr)
    target = source
  replacement = subprocess.Popen(["swaybg", "-i", str(target), "-m", "fill"])
  try:
    deadline = time.monotonic() + 8
    while replacement.poll() is None and time.monotonic() < deadline:
      layers = json.loads(core.command("hyprctl", "-j", "layers"))
      ready = ready_outputs(layers, replacement.pid)
      if ready:
        active = {m["name"] for m in json.loads(core.command("hyprctl", "-j", "monitors"))
                  if m.get("mirrorOf", "none") in ("none", -1, None)}
        if active and active <= ready:
          break
      time.sleep(0.016)
    else:
      raise core.SettingsError("New wallpaper did not appear on all displays.")
    core.command("systemd-notify", f"--pid={replacement.pid}")
    main = core.command("systemctl", "--user", "show", "-p", "MainPID", "--value",
                        "desktop-wallpaper.service").strip()
    if main != str(replacement.pid):
      raise core.SettingsError("Wallpaper service did not adopt the new renderer.")
  except Exception:
    replacement.terminate()
    replacement.wait()
    raise
  os.kill(previous, signal.SIGTERM)
  core.command("systemctl", "--user", "--no-block", "restart", "desktop-preview.service")


if __name__ == "__main__":
  source = core.config_root() / "wallpaper.png"
  if "--handoff" in sys.argv:
    handoff(source, int(os.environ["MAINPID"]))
  elif "--refresh" in sys.argv:
    if source.is_file():
      target = display_copy(source)
      pid = core.command("systemctl", "--user", "show", "-p", "MainPID", "--value", "desktop-wallpaper.service").strip()
      if pid.isdigit() and pid != "0":
        try:
          args = Path(f"/proc/{pid}/cmdline").read_bytes().split(b"\0")
        except FileNotFoundError:
          sys.exit(0)
        if b"swaybg" in args and os.fsencode(target) not in args:
          core.command("systemctl", "--user", "reload-or-restart", "desktop-wallpaper.service")
  elif "--desktop" in sys.argv:
    try:
      source = display_copy(source)
    except Exception as error:
      print(f"Using original wallpaper: {error}", file=sys.stderr)
    os.execlp("swaybg", "swaybg", "-i", str(source), "-m", "fill")
  else:
    publish(source)
