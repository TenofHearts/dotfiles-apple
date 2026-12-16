"""Check references between installed configurations after running ./install.sh."""
import os
from pathlib import Path
import re
import unittest


HOME = Path.home()
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or HOME / ".config")


class ConfigWiring(unittest.TestCase):
    def test_skhd_includes(self):
        entry = CONFIG / "skhd/skhdrc"
        for name in re.findall(r'^\.load\s+"([^"]+)"', entry.read_text(), re.M):
            include = entry.parent / name
            self.assertTrue(include.is_file(), include)

    def test_ghostty_shaders(self):
        entry = HOME / "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
        for line in entry.read_text().splitlines():
            key, _, value = line.partition("=")
            if key.strip() == "custom-shader" and value.strip():
                shader = entry.parent / value.strip()
                self.assertTrue(shader.is_file(), shader)

    def test_omniwm_settings_and_widgets(self):
        settings = CONFIG / "omniwm/settings.luau"
        for name in re.findall(r'require\("([.]/[^"]+)"\)', settings.read_text()):
            for directory in (settings.parent, settings.resolve().parent):
                self.assertTrue((directory / name).is_file(), directory / name)
        shell = CONFIG / "omniwm/shell/default"
        for name in set(re.findall(r'"(wm-[\w-]+)"', (shell / "shell.luau").read_text())):
            widget = shell / "widgets" / name / "init.luau"
            self.assertTrue(widget.is_file(), widget)

    def test_wm_helper(self):
        helper = CONFIG / "wm/wm.sh"
        self.assertTrue(os.access(helper, os.X_OK), helper)
        self.assertTrue(helper.with_name("wm-config.lua").is_file())
        backend = (CONFIG / "wm/backend").read_text().strip()
        self.assertTrue((CONFIG / backend / "help.html").is_file(), backend)
