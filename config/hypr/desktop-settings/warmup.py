"""Hint the kernel about commonly launched programs, without opening windows."""
import os
from pathlib import Path


def warm(path):
  try:
    with path.open("rb") as file:
      for offset in range(0, os.fstat(file.fileno()).st_size, 1024 * 1024):
        os.posix_fadvise(file.fileno(), offset, 1024 * 1024, os.POSIX_FADV_WILLNEED)
  except OSError:
    pass


def prepare(root=Path("/usr")):
  # Leave smaller systems and busy sessions alone. Pages stay reclaimable.
  memory = Path("/proc/meminfo").read_text().split("MemAvailable:")[1].split()[0]
  if int(memory) < 2 * 1024 * 1024:
    return
  for name in ("bin/ghostty", "bin/nautilus", "lib/firefox/firefox",
               "lib/firefox/libxul.so", "lib/firefox/omni.ja", "lib/firefox/browser/omni.ja",
               "bin/wofi", "lib/chromium/chromium", "share/icons/Adwaita/icon-theme.cache", "share/icons/hicolor/icon-theme.cache"):
    warm(root / name)


if __name__ == "__main__":
  prepare()
