"""Publish only a low-resolution, blurred copy for the login screen."""
import os
from pathlib import Path
import subprocess
import tempfile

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
  with tempfile.TemporaryDirectory(dir=directory) as folder:
    temporary = Path(folder) / "preview.png"
    # Blur once at wallpaper change time, before publishing any pixels.
    subprocess.run([
      "magick", str(source), "-thumbnail", "384x384>", "-blur", "0x7",
      "-colorspace", "Gray", "-strip", "-depth", "8", str(temporary),
    ], check=True, timeout=30)
    temporary.chmod(0o644)
    temporary.replace(preview)


if __name__ == "__main__":
  publish(core.config_root() / "wallpaper.png")
