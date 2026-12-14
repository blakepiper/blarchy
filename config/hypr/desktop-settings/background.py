"""Publish only a low-resolution, blurred copy for the login screen."""
import os
from pathlib import Path
import tempfile

import gi
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import GdkPixbuf

import core


def publish(source, directory=Path("/var/lib/desktop-background")):
  if not directory.is_dir() or directory.stat().st_uid != os.getuid():
    return
  preview = directory / "blur.png"
  if not source.is_file():
    preview.unlink(missing_ok=True)
    return
  if preview.is_file() and preview.stat().st_mtime_ns >= source.stat().st_mtime_ns:
    return
  image = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(source), 48, 48, True)
  with tempfile.TemporaryDirectory(dir=directory) as folder:
    temporary = Path(folder) / "preview.png"
    image.savev(str(temporary), "png", [], [])
    temporary.chmod(0o644)
    temporary.replace(preview)


if __name__ == "__main__":
  publish(core.config_root() / "wallpaper.png")
