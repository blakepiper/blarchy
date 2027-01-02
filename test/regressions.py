"""Offline behavior checks for installer helpers and user setup."""

import json
import os
from pathlib import Path
import runpy
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import MagicMock, patch


REPO = Path(__file__).resolve().parents[1]


class RegressionTests(unittest.TestCase):
  def setUp(self):
    self.temporary = tempfile.TemporaryDirectory(prefix="desktop-test-")
    self.root = Path(self.temporary.name)
    self.addCleanup(self.temporary.cleanup)

  def run_bash(self, script, *args, **extra_env):
    env = {
      **os.environ,
      "HOME": str(self.root),
      "INSTALL_REPO": str(REPO),
      **extra_env,
    }
    return subprocess.run(
      ["bash", "-eu", "-o", "pipefail", "-c", script, "test", *map(str, args)],
      cwd=REPO,
      env=env,
      text=True,
      capture_output=True,
    )

  @unittest.skipUnless(shutil.which("magick"), "ImageMagick is optional on test hosts")
  def test_login_preview_blurs_without_removing_color(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import background
    source = self.root / "wallpaper.png"
    subprocess.run(["magick", "-size", "256x256", "xc:red", "xc:blue",
                    "+append", source], check=True)
    with patch.object(background, "cache_target", side_effect=OSError):
      background.publish(source, self.root)
    # The transition should mix red and blue while leaving green absent.
    result = subprocess.check_output([
      "magick", self.root / "blur.png", "-format",
      "%w %[fx:p{191,96}.r] %[fx:p{191,96}.g] %[fx:p{191,96}.b]", "info:",
    ], text=True)
    width, red, green, blue = map(float, result.split())
    self.assertEqual(width, 384)
    self.assertGreater(min(red, blue), 0.25)
    self.assertLess(green, 0.05)

  def test_wallpaper_animates_only_on_selection(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import background
    source = self.root / "wallpaper.png"
    with patch.object(background, "display_copy", return_value="cached.png"), \
         patch.object(background.core, "command") as run:
      background.show(source)
      run.assert_called_once_with("awww", "clear", "1a1b26")
      source.touch()
      background.show(source, animate=True)
      run.assert_called_with("awww", "img", "cached.png", "--resize", "crop",
                             "-t", "wave", "--transition-duration", "1", "--transition-fps", "60")
      run.side_effect = [background.core.SettingsError("starting"), "", "display", ""]
      background.refresh(source)
      run.assert_called_with("awww", "img", "cached.png", "--resize", "crop", "-t", "none")

  def test_wallpaper_cache_tracks_source_and_rotated_displays(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import background
    source = self.root / "wallpaper.png"
    source.write_bytes(b"original")
    monitors = [{"width": 1920, "height": 1080, "transform": 0},
                {"width": 2560, "height": 1440, "transform": 1}]
    with patch.dict(os.environ, XDG_CACHE_HOME=str(self.root)), patch.object(
        background.core, "command", side_effect=lambda *args: json.dumps(monitors)):
      target, width, height = background.cache_target(source)
      self.assertEqual((width, height), (1920, 2560))
      target.write_bytes(b"cache hit")
      self.assertEqual(background.display_copy(source), target)
      monitors.pop()
      changed = background.cache_target(source)[0]
      self.assertNotEqual(changed, target)
      another = self.root / "new.png"
      another.write_bytes(b"replacement")
      another.replace(source)
      self.assertNotEqual(background.cache_target(source)[0], changed)

  def test_application_warmup_skips_low_memory_and_missing_files(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import warmup
    with patch.object(Path, "read_text", return_value="MemAvailable: 1000 kB"), patch.object(warmup, "warm") as warm:
      warmup.prepare(self.root)
      warm.assert_not_called()
    (self.root / "bin").mkdir()
    (self.root / "bin/ghostty").write_bytes(b"test")
    with patch.object(Path, "read_text", return_value="MemAvailable: 4000000 kB"), patch.object(
        os, "posix_fadvise", create=True) as advise:
      warmup.prepare(self.root)
      advise.assert_called_once()

  def test_power_menu_routes_and_cancellation(self):
    menu = REPO / "bin/control-menu"
    tools = self.root / ".local/bin"
    tools.mkdir(parents=True)
    # Only these stubs are on PATH. No real session or power command can run.
    for name in ("wofi", "busctl", "notify-send", "systemctl", "hyprctl", "desktop-settings-apply"):
      stub = tools / name
      stub.write_text("""#!/bin/bash
case ${0##*/} in
  wofi)
    mapfile -t lines
    [[ ${lines[0]} != "Cancel" ]] || exit 1
    echo "${lines[CHOICE]}" ;;
  systemctl)
    if [[ $1 == "is-active" ]]; then
      [[ $* == "is-active --quiet getty@tty6.service" && $GETTY == "active" ]]
    else
      echo "systemctl $*"
    fi ;;
  *) echo "${0##*/} $*" ;;
esac
""")
      stub.chmod(0o755)

    def run(*args, choice=0, getty="active"):
      return subprocess.run([str(menu), *args], env={"HOME": str(self.root), "PATH": str(tools),
                            "CHOICE": str(choice), "GETTY": getty},
                            capture_output=True, check=getty == "active", text=True).stdout

    actions = [line.split("\t")[0] for line in run("--list").splitlines()]
    self.assertEqual(actions, ["lock", "signout", "tty", "suspend", "reboot", "shutdown"])
    expected = ["desktop-settings-apply lock", "hyprctl dispatch hl.dsp.exit()", "SwitchTo u",
                "desktop-settings-apply suspend", "systemctl reboot", "systemctl poweroff"]
    for index, action in enumerate(actions):
      direct = run(action)
      self.assertIn(expected[index], direct)
      self.assertEqual(direct, run(choice=index))
    self.assertEqual(run("tty").count("SwitchTo u"), 1)
    self.assertTrue(run("tty").strip().endswith("SwitchTo u 6"))
    self.assertNotIn("hyprctl", run("tty"))
    unavailable = run("tty", getty="inactive")
    self.assertIn("TTY6 is unavailable", unavailable)
    self.assertNotIn("SwitchTo", unavailable)
    self.assertNotIn("SwitchTo", run("signout"))

  def test_quick_layout_recovers_without_losing_docked_choice(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import hyprland
    panel = dict(name="panel", identity="Internal", enabled=True, rotation="normal", scale=1.5,
                 mode="1920x1080", rate="60", modes={"1920x1080": ["60"]})
    dock = dict(panel, name="external", identity="External", scale=1)
    live = [panel, dock]
    saved = hyprland.validate_display(hyprland.quick_layout(live, "external", "only"), live)
    disabled = dict(panel, enabled=False, mode=None, rate=None)
    self.assertTrue(hyprland.saved_display([disabled], saved)["outputs"][0]["enabled"])
    restored = hyprland.saved_display([panel, dict(dock, name="new")], saved)
    self.assertFalse(restored["outputs"][0]["enabled"])
    self.assertTrue(restored["outputs"][1]["primary"])
    extended = hyprland.quick_layout(live, "panel", "extend")
    self.assertEqual(extended["outputs"][1]["x"], 1280)
    with patch.object(hyprland, "outputs", return_value=[disabled]), patch.object(hyprland, "hypr_change") as change:
      hyprland.restore_display(saved["outputs"])
    self.assertIn('output = "panel", disabled = false', change.call_args.args[1])

  def test_settings_dispatch_preserves_page_and_runtime(self):
    qs = self.root / "qs"
    qs.write_text('#!/bin/bash\nprintf "%s " "$@"\n')
    qs.chmod(0o755)
    env = dict(os.environ, PATH=f"{self.root}:{os.environ['PATH']}")
    for args, page in (([], "display"), (["--page", "input"], "input")):
      output = subprocess.check_output([REPO / "bin/desktop-settings", *args], env=env, text=True)
      self.assertEqual(output.strip(), f"ipc call desktop settings {page}")
    result = subprocess.check_output([REPO / "bin/desktop-settings-apply", "--help"], env=env, text=True)
    self.assertIn("display-preview", result)

  def test_theme_reloads_ghostty_service_and_prepared_windows(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import themes
    clients = []
    for pid in (1, 2, 3, 4, 5, 6):
      proc = self.root / str(pid)
      proc.mkdir()
      (proc / "exe").symlink_to("/usr/bin/ghostty" if pid != 4 else "/usr/bin/other")
      (proc / "cmdline").write_bytes(b"ghostty\0--config-default-files=false\0" if pid == 5 else b"ghostty\0")
      (proc / "status").write_text("SigCgt: 0000000000000000" if pid == 6 else "SigCgt: 0000000000000800")
      if pid != 1:
        clients.append({"class": "com.mitchellh.ghostty", "pid": pid,
                        "workspace": {"name": "special:ready-terminal" if pid == 3 else "1"}})
    clients.append(clients[0])
    with patch.object(themes.core, "command", side_effect=[json.dumps(clients), "1"]), \
         patch.object(themes.os, "pidfd_open", side_effect=lambda pid: pid), \
         patch.object(themes.os, "close"), patch.object(themes.signal, "pidfd_send_signal") as send:
      themes.reload_ghostty(self.root)
    self.assertCountEqual([call.args for call in send.call_args_list],
                          [(pid, themes.signal.SIGUSR2) for pid in (1, 2, 3)])

  def test_theme_folder_icons(self):
    from xml.etree import ElementTree
    icons = REPO / "etc/icons"
    expected = {p.name for p in (icons / "Frost/scalable/places").glob("*.svg")}
    for manifest in (REPO / "themes").glob("*/theme.json"):
      name = json.loads(manifest.read_text())["interface"]["icon-theme"]
      self.assertIn("Inherits=Adwaita", (icons / name / "index.theme").read_text())
      for filename in expected:
        ElementTree.parse(icons / name / "scalable/places" / filename)
      for ini in manifest.parent.glob("config/gtk-*/settings.ini"):
        for line in ini.read_text().splitlines():
          if line.startswith("gtk-icon-theme-name="):
            self.assertEqual(line, "gtk-icon-theme-name=" + name)

  def test_fastfetch_themes_include_system_information(self):
    for manifest in (REPO / "themes").glob("*/theme.json"):
      config = REPO / "config" if manifest.parent.name == "liquid-glass" else manifest.parent / "config"
      path = config / "fastfetch/config.jsonc"
      self.assertTrue(path.is_file(), f"Missing Fastfetch colors for {manifest.parent.name}")
      required = {"os", "kernel", "cpu", "memory"}
      self.assertTrue(required.issubset(json.loads(path.read_text())["modules"]))
      if shutil.which("fastfetch"):
        output = subprocess.check_output(["fastfetch", "--config", path, "--format", "json"], timeout=10)
        self.assertTrue(required.issubset(row["type"].lower() for row in json.loads(output)))

  def test_shell_background_matches_ghostty(self):
    ghostty = dict(line.split(" = ", 1) for line in
                   (REPO / "config/ghostty/appearance").read_text().splitlines() if " = " in line)
    shell = REPO / "config/quickshell"
    theme = (shell / "Theme.qml").read_text()
    self.assertIn(f'property color surface: "{ghostty["background"]}"', theme)
    self.assertIn(f'property real windowOpacity: {ghostty["background-opacity"]}\n', theme)
    for window in ("SettingsWindow.qml", "Launcher.qml"):
      self.assertIn("Theme.surface : Theme.windowGlass", (shell / window).read_text())

  def test_shortcuts_show_physical_keys_and_descriptions(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import hyprland
    bindings = [
      dict(key="", keycode=10, modmask=64, description="Switch to workspace 1", arg="81"),
      dict(key="", keycode=19, modmask=65, description="Move focused window to workspace 10"),
      dict(key="", keycode=24, modmask=65, description="Switch to TTY6"),
      dict(key="Space", keycode=0, modmask=64, description="Search applications", arg="14"),
    ]
    with patch.object(hyprland, "hypr_json", return_value=bindings):
      self.assertEqual(hyprland.shortcut_reference(), [
        ("Super + 1", "Switch to workspace 1"),
        ("Super + Shift + 0", "Move focused window to workspace 10"),
        ("Super + Shift + Q", "Switch to TTY6"),
        ("Super + Space", "Search applications"),
      ])

  def test_settings_never_falls_back_to_a_second_app(self):
    qs = self.root / "qs"
    qs.write_text("#!/bin/bash\nexit 17\n")
    qs.chmod(0o755)
    env = dict(os.environ, PATH=f"{self.root}:{os.environ['PATH']}")
    result = subprocess.run([REPO / "bin/desktop-settings"], env=env)
    self.assertEqual(result.returncode, 17)
    self.assertFalse((REPO / "config/hypr/desktop-settings/ui.py").exists())

  def test_settings_backend_delegates_device_changes(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import shell
    with patch.object(shell.hyprland, "save_input") as save, patch.object(shell.hyprland, "input_state"):
      shell.read_page("input", "pointer", "touchpad", '{"tapping":true}')
      save.assert_called_once_with({"key": "touchpad"}, {"tapping": True}, restore=False)
    with patch.object(shell.core, "play_test_sound") as play, patch.object(shell.core, "audio_state"):
      shell.read_page("audio", "sink", "speakers", "test")
      play.assert_called_once_with("speakers")

  def test_carousel_reuses_previews_and_replaces_stale_crops(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import previews
    try:
      import gi
    except ImportError:
      self.skipTest("GdkPixbuf bindings unavailable")
    image = self.root / "test #1.png"
    shutil.copy(REPO / "config/quickshell/arch-white.png", image)
    cache = self.root / "cards"
    first = previews.prepare(self.root, cache)
    card, = cache.glob("*.jpg")
    self.assertEqual(first[image.name], card.as_uri())
    stamp = card.stat().st_mtime_ns
    self.assertEqual(first, previews.prepare(self.root, cache))
    self.assertEqual(stamp, card.stat().st_mtime_ns)
    os.utime(image, (10, 10))
    self.assertNotEqual(first, previews.prepare(self.root, cache))
    self.assertFalse(card.exists())
    image.unlink()
    self.assertEqual(previews.prepare(self.root, cache), {})
    self.assertFalse(list(cache.glob("*.jpg")))

  def test_wallpaper_picker_local_files(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import shell
    try:
      import gi
    except ImportError:
      self.skipTest("GdkPixbuf bindings unavailable")
    image = self.root / "sky #1.png"
    shutil.copy(REPO / "config/quickshell/arch-white.png", image)
    with patch.object(shell.core, "config_root", return_value=self.root), \
         patch.object(shell.background, "display_copy"), patch.object(shell.core, "command") as run:
      uri = shell.read_page("wallpaper", image.as_uri())
      run.assert_called_once_with("systemctl", "--user", "reload-or-restart", "desktop-wallpaper.service")
      self.assertEqual(uri, (self.root / "wallpaper.png").as_uri())
      with self.assertRaises(ValueError):
        shell.set_wallpaper("https://example.org/image.png")

  def test_extended_display_from_integer_scale_mirror(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import hyprland
    panel = dict(id=0, name="panel", width=1920, height=1080, refreshRate=60,
                 scale=1, transform=0, x=0, y=0, mirrorOf="1")
    dock = dict(panel, id=1, name="dock", mirrorOf="none", refreshRate=120,
                availableModes=["1920x1080@120.00Hz", "3840x2160@30.00Hz"])
    live = hyprland.parse_outputs([panel, dock])
    self.assertEqual(str(live[1]["scale"]), "1.0")
    self.assertEqual(hyprland.primary_output(live), "dock")
    self.assertEqual(hyprland.choose_rate(live[1], "3840x2160"), "30.00")
    plan = hyprland.saved_display(live, {"layout": "extend", "outputs": [dict(live[1], primary=True)]})
    extended = hyprland.arranged_outputs(plan)
    self.assertEqual(extended[0]["x"], 1920)
    self.assertTrue(all(item["mirror"] is None for item in extended))

  def test_dock_renumbering_and_laptop_fallback(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]):
      import hyprland
    panel = dict(name="panel", identity="Internal", mode="1920x1080", rate="60",
                 rotation="normal", scale=1.5, enabled=True, primary=False, x=1920, y=0)
    dock = dict(panel, name="old", identity="External 123", scale=1, rate="120", primary=True, x=0)
    saved = {"layout": "mirror", "outputs": [panel, dock]}
    internal = dict(panel, modes={"1920x1080": ["60"]})
    external = dict(dock, name="new", mode="3840x2160", rate="30",
                    modes={"3840x2160": ["30"], "1920x1080": ["120"]})
    alone = hyprland.saved_display([internal], saved)["outputs"][0]
    self.assertTrue(alone["primary"])
    self.assertEqual(alone["x"], 0)
    plan = hyprland.saved_display([internal, external], saved)
    left, right = hyprland.arranged_outputs(plan)
    self.assertEqual(left["mirror"], "new")
    self.assertEqual((right["mode"], right["rate"]), ("1920x1080", "120"))
    other = dict(external, name="old", identity="Different")
    self.assertEqual(hyprland.match_displays([other], [dock]), {})
    self.assertEqual(panel["x"], 1920)

  def test_chromium_ad_blocking_policy(self):
    policy = REPO / "etc/chromium/policies/managed/ublock.json"
    self.assertEqual(json.loads(policy.read_text())["ExtensionInstallForcelist"], [
      "ddkjiahejlhfcafbddmgiahcphecmpfh;https://clients2.google.com/service/update2/crx"
    ])

  def test_theme_round_trip_and_rollback(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]), \
         patch.dict(os.environ, HOME=str(self.root), XDG_CONFIG_HOME=str(self.root / ".config")):
      import themes
      import core
      catalog = themes.catalog()
      shutil.copytree(REPO / "themes", catalog)
      default = catalog / themes.DEFAULT
      shutil.copytree(REPO / "config", default / "config")
      themes.apply(themes.DEFAULT, live=False)
      wallpaper = core.config_root() / "wallpaper.png"
      self.assertEqual(wallpaper.read_bytes(), (default / "wallpaper.png").read_bytes())
      self.assertIn("torn-paper", [item["id"] for item in themes.choices()])
      self.assertTrue(themes.choices()[0]["active"])
      import background
      themes.apply("torn-paper", live=False)
      self.assertEqual(background.placement(wallpaper), ["--resize", "fit", "--fill-color", "b0ad8a"])
      self.assertIn("Nimbus Mono PS", (core.config_home() / "ghostty/appearance").read_text())
      self.assertIn("PaperLabel", (core.config_home() / "quickshell/Bar.qml").read_text())
      self.assertIn("osaka-jade", [item["id"] for item in themes.choices()])
      self.assertIn("nord", [item["id"] for item in themes.choices()])
      self.assertIn("macos", [item["id"] for item in themes.choices()])
      themes.apply("macos", live=False)
      self.assertEqual(wallpaper.read_bytes(), (catalog / "macos/wallpaper.png").read_bytes())
      self.assertIn("desktop-coastal-dock", (core.config_home() / "quickshell/Bar.qml").read_text())
      self.assertIn("Coastal", (core.config_home() / "gtk-4.0/settings.ini").read_text())
      # Inline types added to a previously loaded QML file can fail on hot reload.
      for theme in themes.choices():
        for relative in themes.FILES:
          source = catalog / theme["id"] / "config" / relative
          if source.suffix == ".qml" and source.is_file():
            self.assertNotRegex(source.read_text(), r"(?m)^\s*component\s+\w+\s*:", str(source))
      widgets = ["ControlsBar.qml", "StatusButton.qml"]
      for widget in widgets:
        self.assertEqual((core.config_home() / "quickshell" / widget).read_bytes(),
                         (catalog / "macos/config/quickshell" / widget).read_bytes())
      themes.apply("nord", live=False)
      for widget in widgets:
        self.assertEqual((core.config_home() / "quickshell" / widget).read_bytes(),
                         (REPO / "config/quickshell" / widget).read_bytes())
      self.assertNotIn("Coastal", (core.config_home() / "gtk-4.0/settings.ini").read_text())
      self.assertEqual(wallpaper.read_bytes(), (catalog / "nord/wallpaper.png").read_bytes())
      self.assertIn("#2e3440", (core.config_home() / "ghostty/appearance").read_text())
      self.assertIn("desktop-nord-bar", (core.config_home() / "quickshell/Bar.qml").read_text())
      themes.apply("osaka-jade", live=False)
      self.assertEqual(wallpaper.read_bytes(), (catalog / "osaka-jade/wallpaper.png").read_bytes())
      self.assertIn("#111c18", (core.config_home() / "ghostty/appearance").read_text())
      self.assertEqual((core.config_home() / "quickshell/Bar.qml").read_bytes(),
                       (catalog / "osaka-jade/config/quickshell/Bar.qml").read_bytes())
      themes.apply(themes.DEFAULT, live=False)
      self.assertEqual(background.placement(wallpaper), ["--resize", "crop"])
      self.assertEqual((core.config_home() / "quickshell/Bar.qml").read_text(),
                       (REPO / "config/quickshell/Bar.qml").read_text())
      wallpaper.write_bytes(b"custom wallpaper")
      ghost = core.config_home() / "ghostty/appearance"
      ghost.write_text("local edits")
      bar = core.config_home() / "quickshell/Bar.qml"
      original = bar.read_text()
      fixture = catalog / "fixture"
      shutil.copytree(REPO / "themes/liquid-glass", fixture)
      (fixture / "config/quickshell").mkdir(parents=True)
      (fixture / "config/quickshell/Bar.qml").write_text("// test\n" + original)
      with self.assertRaises(ValueError):
        themes.apply("../fixture", live=False)
      with patch.object(themes, "PUBLIC", self.root), patch.object(core, "command", return_value="true"), \
           patch.object(themes, "reload_desktop", side_effect=[core.SettingsError("failed"), None]) as reload:
        with self.assertRaisesRegex(core.SettingsError, "failed"):
          themes.apply("fixture")
        reload.assert_called_with(True)
      self.assertEqual(themes.active(), themes.DEFAULT)
      self.assertEqual(bar.read_text(), original)
      self.assertEqual(wallpaper.read_bytes(), b"custom wallpaper")
      themes.apply("fixture", live=False)
      self.assertTrue(bar.read_text().startswith("// test"))
      self.assertEqual(wallpaper.read_bytes(), (fixture / "wallpaper.png").read_bytes())
      wallpaper.write_bytes(b"other wallpaper")
      themes.apply(themes.DEFAULT, live=False)
      self.assertEqual(wallpaper.read_bytes(), b"custom wallpaper")
      self.assertEqual(bar.read_text(), original)
      self.assertEqual(ghost.read_text(), "local edits")
      themes.apply("fixture", live=False)
      self.assertEqual(wallpaper.read_bytes(), b"other wallpaper")
      (fixture / "preview.jpg").write_bytes(b"invalid")
      with self.assertRaises(ValueError):
        themes.apply("fixture", live=False)

  def test_firefox_theme_seeds_only_missing_styles(self):
    with patch.object(sys, "path", [str(REPO / "config/hypr/desktop-settings"), *sys.path]), \
         patch.dict(os.environ, HOME=str(self.root), XDG_CONFIG_HOME=str(self.root / ".config")):
      import themes
      css = self.root / ".config/firefox/userChrome.css"
      css.parent.mkdir(parents=True)
      css.write_text("theme")
      for root in (".mozilla/firefox", ".config/mozilla/firefox"):
        profile = self.root / root / "profile"
        profile.mkdir(parents=True)
        (profile / "prefs.js").touch()
        target = profile / "chrome/userChrome.css"
        themes.seed_firefox()
        self.assertEqual(target.read_text(), "theme")
        target.unlink()
        target.write_text("custom")
        themes.seed_firefox()
        self.assertEqual(target.read_text(), "custom")

  def test_user_setup_retry_preserves_config_and_seeds_liquid_glass(self):
    extension = "ponfpcnoihfmfllpaingbgckeeldkhle"
    policy = REPO / "etc/chromium/policies/managed/youtube.json"
    settings = json.loads(policy.read_text())["ExtensionSettings"][extension]
    self.assertEqual(settings["installation_mode"], "force_installed")
    storage = self.root / ".config/chromium/Default/Local Extension Settings" / extension
    database = MagicMock()
    with patch.dict(os.environ, CHROME_CONFIG_HOME=str(self.root / ".config")), \
         patch.dict(sys.modules, plyvel=database):
      runpy.run_path(str(REPO / "install/youtube.py"))
    database.DB.assert_called_once_with(str(storage), create_if_missing=True, error_if_exists=True)
    database.DB.return_value.__enter__.return_value.put.assert_called_once_with(
      b"theatermode", b"true", sync=True)

    storage.mkdir(parents=True)
    (storage / "CURRENT").write_text("existing")
    command = ["bash", str(REPO / "install/user.sh")]
    env = {
      **os.environ,
      "HOME": str(self.root),
      "CHROME_CONFIG_HOME": str(self.root / ".config"),
      "INSTALL_REPO": str(REPO),
    }
    subprocess.run(command, env=env, check=True, capture_output=True)

    self.assertEqual((storage / "CURRENT").read_text(), "existing")
    flags = self.root / ".config/chromium-flags.conf"
    layout = self.root / ".config/x-layout"
    self.assertEqual(flags.read_text(), f"--load-extension={layout}\n")
    script, = json.loads((layout / "manifest.json").read_text())["content_scripts"]
    self.assertEqual(script, {"matches": ["https://x.com/*"], "css": ["timeline.css"]})
    self.assertTrue((layout / "timeline.css").is_file())
    flags.write_text("--custom-flag\n")
    ghostty = self.root / ".config/ghostty/config"
    self.assertEqual(ghostty.read_text(), (REPO / "config/ghostty/config").read_text())
    nvim = self.root / ".config/nvim/init.lua"
    self.assertIn('and logo or "blarchy"', nvim.read_text())
    btop = self.root / ".config/btop"
    self.assertIn('color_theme = "liquid-glass"', (btop / "btop.conf").read_text())
    self.assertTrue((btop / "themes/liquid-glass.theme").is_file())
    quickshell = self.root / ".config/quickshell/shell.qml"
    self.assertTrue(quickshell.is_file())
    self.assertFalse((self.root / ".mozilla/firefox").exists())

    ghostty.write_text("user terminal settings\n")
    nvim.write_text("-- user config\n")
    subprocess.run(command, env=env, check=True, capture_output=True)
    self.assertEqual(flags.read_text(), "--custom-flag\n")
    self.assertEqual(ghostty.read_text(), "user terminal settings\n")
    self.assertEqual(nvim.read_text(), "-- user config\n")

    bashrc = (self.root / ".bashrc").read_text()
    self.assertEqual(bashrc.count("# >>> desktop setup >>>"), 1)
    self.assertEqual(bashrc.count("source /usr/share/blesh/ble.sh --attach=none"), 1)
    subprocess.run(["bash", "-n", str(self.root / ".bashrc")], check=True)
    self.assertLess(bashrc.index("source /usr/share/blesh"), bashrc.index("starship init bash"))
    self.assertNotIn("starship prompt", bashrc)
    self.assertNotRegex(bashrc, r"\bstty\b")
    self.assertIn("bleopt term_synchronized_update_mode=on", bashrc)
    self.assertEqual(bashrc.count("starship init bash"), 1)
    console = subprocess.run(
      ["bash", "--noprofile", "--rcfile", str(self.root / ".bashrc"), "-ic",
       'printf "%s" "$PS1${BLE_VERSION-}"'],
      env={"HOME": str(self.root), "TERM": "linux", "PATH": os.environ["PATH"]},
      check=True, capture_output=True, text=True)
    self.assertEqual(console.stdout, r"[\u@\h \W]\$ ")
    for helper in (
      "control-menu", "desktop-session",
      "desktop-settings", "desktop-settings-apply", "desktop-status",
      "displays", "keep-awake", "screenshot", "session-controls", "settings-menu",
      "system-info",
    ):
      installed = self.root / ".local/bin" / helper
      self.assertTrue(installed.is_file(), helper)
      self.assertTrue(os.access(installed, os.X_OK), helper)
    self.assertFalse((self.root / ".local/bin/network-settings").exists())

  def test_keyring_pam_rules_are_idempotent_for_tty_login(self):
    original = "# Keep the Arch authentication stack\nauth include system-local-login\n"
    for service in ("login", "passwd"):
      (self.root / service).write_text(original)
    script = 'source install/pam.sh; configure_keyring_pam "$1"'
    for _ in range(2):
      result = self.run_bash(script, self.root)
      self.assertEqual(result.returncode, 0, result.stderr)

    login = (self.root / "login").read_text()
    self.assertTrue(login.startswith(original))
    self.assertEqual(login.count("auth optional pam_gnome_keyring.so"), 1)
    self.assertEqual(login.count("session optional pam_gnome_keyring.so auto_start"), 1)
    self.assertEqual((self.root / "passwd").read_text().count(
      "password optional pam_gnome_keyring.so"), 1)
    self.assertFalse((self.root / "sddm").exists())

  def test_hardware_packages_remain_machine_specific(self):
    script = '''
source install/hardware.sh
lsusb() { return 1; }
lspci() { return 1; }
installer_detect_form_factor "$1" >/dev/null
installer_detect_bluetooth "$1" >/dev/null
printf '%s' "${INSTALL_HW_PACKAGES[*]-}"
'''
    for chassis, backlight, bluetooth, expected in (
      ("3", False, False, ""),
      ("9", False, False, "power-profiles-daemon brightnessctl"),
      ("3", True, False, "brightnessctl"),
      ("3", False, True, "bluez bluez-utils blueman"),
    ):
      with tempfile.TemporaryDirectory(dir=self.root) as temporary:
        sysfs = Path(temporary)
        dmi = sysfs / "class/dmi/id"
        dmi.mkdir(parents=True)
        (dmi / "chassis_type").write_text(chassis)
        if backlight:
          (sysfs / "class/backlight/panel").mkdir(parents=True)
        if bluetooth:
          (sysfs / "class/bluetooth/hci0").mkdir(parents=True)
        result = self.run_bash(script, sysfs)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, expected)

  def test_nvidia_uses_current_driver_and_installed_kernel_headers(self):
    for name in ("linux", "linux-lts"):
      directory = self.root / name
      directory.mkdir()
      (directory / "pkgbase").write_text(name)
    script = r'''
source install/hardware.sh
pacman() {
  case $2 in
    nvidia-utils) printf 'Version : 999.12.34-1\n' ;;
    linux-headers|linux-lts-headers) return 0 ;;
    *) return 1 ;;
  esac
}
curl() {
  [[ $* == *"/999.12.34/README.md"* ]] || return 1
  printf '| Test GPU | 2684 |\n'
}
installer_nvidia_packages '2684 10de 1234'
[[ " ${INSTALL_HW_PACKAGES[*]} " == *" linux-headers "* ]]
[[ " ${INSTALL_HW_PACKAGES[*]} " == *" linux-lts-headers "* ]]
[[ " ${INSTALL_HW_PACKAGES[*]} " == *" nvidia-open-dkms "* ]]
[[ " ${INSTALL_HW_PACKAGES[*]} " == *" nvidia-utils "* ]]
[[ " ${INSTALL_HW_PACKAGES[*]} " != *" lib32-"* ]]
'''
    result = self.run_bash(script, INSTALL_MODULES_PATH=str(self.root))
    self.assertEqual(result.returncode, 0, result.stderr)

  def test_battery_charge_limits_are_written_idempotently(self):
    for name in ("BAT0", "BAT1", "BAT2"):
      (self.root / name).mkdir()
    end = self.root / "BAT0/charge_control_end_threshold"
    end.write_text("100\n")
    start = self.root / "BAT1/charge_control_start_threshold"
    start.write_text("90\n")
    command = ["bash", str(REPO / "etc/lib/battery-charge-limit"), str(self.root)]
    for _ in range(2):
      result = subprocess.run(command, capture_output=True, text=True)
      self.assertEqual(result.returncode, 0, result.stderr)
    self.assertEqual(end.read_text(), "80\n")
    self.assertEqual(start.read_text(), "75\n")

  def test_nightlight_level_cycles_in_user_state(self):
    state_home = self.root / "state"
    env = {
      "HOME": str(self.root),
      "XDG_CONFIG_HOME": str(self.root / "config"),
      "XDG_STATE_HOME": str(state_home),
      "WAYLAND_DISPLAY": "",
    }
    command = ["bash", str(REPO / "bin/session-controls"), "nightlight-cycle"]
    expected = ("50", "100", "0")
    for level in expected:
      result = subprocess.run(command, env={**os.environ, **env}, capture_output=True, text=True)
      self.assertEqual(result.returncode, 0, result.stderr)
      self.assertEqual((state_home / "desktop-session/nightlight-level").read_text().strip(), level)


if __name__ == "__main__":
  unittest.main()
