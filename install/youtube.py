"""Seed Enhancer's local storage before Chromium first launches."""

import json
import os
from pathlib import Path

policy = Path(__file__).resolve().parents[1] / "etc/chromium/policies/managed/youtube.json"
extension, = json.loads(policy.read_text())["ExtensionSettings"]
config = os.getenv("CHROME_CONFIG_HOME") or os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config"
settings = Path(config) / "chromium/Default/Local Extension Settings" / extension

# Preserve existing extension preferences, including a later opt-out.
if not settings.exists() and not settings.is_symlink():
  import plyvel

  settings.parent.mkdir(parents=True, exist_ok=True)
  with plyvel.DB(str(settings), create_if_missing=True, error_if_exists=True) as storage:
    storage.put(b"theatermode", b"true", sync=True)
