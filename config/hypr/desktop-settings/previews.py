"""Build private portrait crops for the wallpaper carousel."""
import hashlib
import json
import os
from pathlib import Path
import sys
import tempfile
from urllib.parse import unquote, urlsplit

import background
import core


def prepare(folder, cache):
  import gi
  gi.require_version("GdkPixbuf", "2.0")
  from gi.repository import GdkPixbuf
  cache.mkdir(mode=0o700, parents=True, exist_ok=True)
  images = {}
  with core.lock_file(cache / ".lock"):
    for source in folder.iterdir():
      if source.suffix.lower() not in (".jpg", ".jpeg", ".png", ".webp", ".bmp") or not source.is_file():
        continue
      try:
        stat = source.stat()
        key = f"{source}:{stat.st_ino}:{stat.st_mtime_ns}:{stat.st_size}"
        target = cache / (hashlib.sha256(os.fsencode(key)).hexdigest() + ".jpg")
        if not target.exists():
          image = GdkPixbuf.Pixbuf.new_from_file_at_scale(str(source), -1, 800, True).apply_embedded_orientation()
          w, h = image.get_width(), image.get_height()
          width = min(w, round(h * 0.45))
          crop = image.new_subpixbuf((w - width) // 2, 0, width, h)
          with tempfile.TemporaryDirectory(dir=cache) as tmp:
            path = Path(tmp) / "card.jpg"
            crop.savev(str(path), "jpeg", ["quality"], ["92"])
            path.replace(target)
        images[source.name] = target.as_uri()
      except Exception as error:
        print(error, file=sys.stderr)
    live = set(images.values())
    for old in cache.glob("*.jpg"):
      if old.as_uri() not in live:
        old.unlink(missing_ok=True)
  return images


if __name__ == "__main__":
  os.nice(10)
  folder = Path(unquote(urlsplit(sys.argv[1]).path))
  print(json.dumps(prepare(folder, background.cache_dir() / "cards")))
