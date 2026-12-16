#!/usr/bin/env python3
"""Idempotent configuration links; no third-party Python dependencies."""
import argparse
import os
import shutil
import subprocess
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
GHOSTTY_DIR = "Library/Application Support/com.mitchellh.ghostty"
BACKEND = ".config/wm/backend"
APPS = {
    "aerospace": {
        ".config/aerospace/aerospace.toml": "config/aerospace/aerospace.toml",
        ".config/aerospace/help.html": "config/aerospace/help.html",
    },
    "codex": {
        ".codex/cx.py": "config/ai/codex/cx.py",
        ".codex/dotfiles.config.toml": "config/ai/codex/dotfiles.config.toml",
    },
    "cowsay": {".config/cowsay/stegosaurus_and_cat.cow": "config/cowsay/stegosaurus_and_cat.cow"},
    "freerdp": {
        ".config/freerdp/sdl-freerdp.json": "config/freerdp/sdl-freerdp.json",
        ".config/freerdp/connection.rdp.example": "config/freerdp/connection.rdp.example",
        ".config/freerdp/rdp.zsh": "config/freerdp/rdp.zsh",
    },
    "ghostty": {
        f"{GHOSTTY_DIR}/config.ghostty": "config/tty/ghostty/config.ghostty",
        f"{GHOSTTY_DIR}/cursor_tail.glsl": "config/tty/ghostty/cursor_tail.glsl",
    },
    "git": {
        ".gitconfig": "config/git/.gitconfig",
        ".gitignore_global": "config/git/.gitignore_global",
    },
    "homebrew": {".Brewfile": "Brewfile"},
    "karabiner": {".config/karabiner": "config/karabiner"},
    "keyboard-layouts": {
        "Library/Keyboard Layouts/QWERTY no option.keylayout": "config/keyboard-layouts/QWERTY no option.keylayout",
    },
    "kitty": {".config/kitty/kitty.conf": "config/tty/kitty/kitty.conf"},
    "nvim": {".config/nvim": "config/nvim"},
    "oh-my-posh": {".config/oh-my-posh/theme.omp.json": "config/oh-my-posh/theme.omp.json"},
    "omniwm": {
        ".config/omniwm/settings.shared.luau": "config/omniwm/settings.shared.luau",
        ".config/omniwm/settings.luau": "config/omniwm/settings.luau",
        ".config/omniwm/shell/default/lib/look.luau": "config/omniwm/shell/lib/look.luau",
        ".config/omniwm/shell/default/shell.luau": "config/omniwm/shell/shell.luau",
        ".config/omniwm/shell/default/widgets/wm-mode": "config/omniwm/shell/widgets/wm-mode",
        ".config/omniwm/shell/default/widgets/wm-layout": "config/omniwm/shell/widgets/wm-layout",
        ".config/omniwm/shell/default/widgets/wm-spacing": "config/omniwm/shell/widgets/wm-spacing",
        ".config/omniwm/init.luau": "config/omniwm/init.luau",
        ".config/omniwm/help.html": "config/omniwm/help.html",
    },
    "opencode": {
        ".config/opencode/dotfiles.config.json": "config/ai/opencode/dotfiles.config.json",
        ".config/opencode/personal-instructions.md": "config/ai/opencode/personal-instructions.md",
        ".config/opencode/cli.json": "config/ai/opencode/cli.json",
    },
    "rime": {
        f"Library/Rime/{source.name}": str(source.relative_to(ROOT))
        for source in sorted((ROOT / "config/rime").glob("*.custom.yaml"))
    },
    "sketchybar": {".config/sketchybar": "config/sketchybar"},
    "skhd": {
        ".config/skhd/skhdrc": "config/skhd/skhdrc",
        ".config/skhd/apps": "config/skhd/apps",
        ".config/skhd/wm": "config/aerospace/skhdrc",
    },
    "tmux": {".tmux.conf": "config/tmux/.tmux.conf"},
    "vscode": {
        "Library/Application Support/Code/User/keybindings.json": "config/vscode/keybindings.json",
    },
    "wm": {
        ".config/wm/wm.sh": "config/wm/scripts/wm.sh",
        ".config/wm/wm-config.lua": "config/wm/scripts/wm-config.lua",
        BACKEND: "config/wm/aerospace",
    },
    "zsh": {
        ".zprofile": "config/zsh/.zprofile",
        ".zshrc": "config/zsh/.zshrc",
    },
}
SUBMODULES = {"ghostty": "tty", "kitty": "tty", "codex": "ai", "opencode": "ai",
              "nvim": "nvim", "tmux": "tmux", "freerdp": "freerdp"}


def prepare(only):
    if only is None or only in SUBMODULES:
        command = ["git", "-C", str(ROOT), "submodule", "update", "--init", "--recursive"]
        if only:
            command.extend(["--", "config/" + SUBMODULES[only]])
        subprocess.run(command, check=True)
    if only in (None, "aerospace", "omniwm"):
        subprocess.run(["lua", str(ROOT / "config/wm/scripts/wm-config.lua"), only or "all"],
                       check=True)


def linked(dest, source):
    return dest.is_symlink() and dest.resolve() == source.resolve()


def destination(home, name):
    # An explicit alternate home must never write into the caller's XDG tree.
    xdg = os.environ.get("XDG_CONFIG_HOME")
    wm_dirs = (".config/wm/", ".config/skhd/", ".config/aerospace/", ".config/omniwm/")
    if home == Path.home() and xdg and (name.startswith(wm_dirs) or name == ".config/sketchybar"):
        if not Path(xdg).is_absolute():
            raise ValueError("XDG_CONFIG_HOME must be absolute")
        return Path(xdg) / name.split("/", 1)[1]
    return home / name


def selected_files(home, only=None):
    groups = APPS.values() if only is None else [APPS[only]]
    files = {name: src for group in groups for name, src in group.items()}
    if BACKEND in files:
        selected = destination(home, BACKEND)
        if selected.is_file():
            backend = selected.read_text().strip()
            if backend not in ("aerospace", "omniwm"):
                raise ValueError(f"Unknown installed backend: {backend!r}")
            files[BACKEND] = f"config/wm/{backend}"
    return files


def install(home, dry_run, files=None, force=False):
    files = selected_files(home) if files is None else files
    pending = []
    for name, src in files.items():
        dest, source = destination(home, name), ROOT / src
        if not linked(dest, source):
            # The old OmniWM shortcut include was removed in favor of native bindings.
            legacy = name == ".config/skhd/wm" and linked(dest, ROOT / "config/omniwm/skhdrc")
            if os.path.lexists(dest) and not force and not legacy:
                print(f"Skip existing configuration: {dest} (use --force to replace)")
                continue
            pending.append((dest, source))
    for dest, source in pending:
        if not source.exists():
            # install.sh seeds these before linking, but a dry run never generates files.
            generated = source.relative_to(ROOT).as_posix() in {
                "config/aerospace/aerospace.toml", "config/omniwm/settings.luau",
            }
            if not (dry_run and generated):
                raise RuntimeError(f"Missing source: {source}")
        # Never follow a parent directory link into an unrelated checkout.
        for parent in dest.parents:
            if parent == home:
                break
            if parent.is_symlink():
                raise RuntimeError(f"Symlinked parent needs manual review: {parent}")
    if not pending:
        print("No configuration links to install.")
        return
    for dest, source in pending:
        print(f"{'Replace and link' if os.path.lexists(dest) else 'Link'} {dest} -> {source}")
    if dry_run:
        return
    # Retain Karabiner assets and automatic backups through directory linking.
    old_karabiner = home / ".config/karabiner"
    if (any(dest == old_karabiner for dest, _ in pending) and old_karabiner.is_dir()
            and not linked(old_karabiner, ROOT / "config/karabiner")):
        for name in ("assets", "automatic_backups"):
            source = old_karabiner / name
            dest = ROOT / "config/karabiner" / name
            if source.exists():
                if dest.exists():
                    raise RuntimeError(f"Refusing to merge Karabiner runtime data: {dest}")
                shutil.copytree(source, dest, symlinks=True)
    for dest, source in pending:
        dest.parent.mkdir(parents=True, exist_ok=True)
        if not dest.is_symlink() and dest.is_dir():
            shutil.rmtree(dest)
        elif os.path.lexists(dest):
            dest.unlink()
        dest.symlink_to(os.path.relpath(source, dest.parent.resolve()), target_is_directory=source.is_dir())
    if ".config/karabiner" in files:
        print("Restart Karabiner.")
    if any(name.startswith("Library/Rime/") for name in files):
        print("Use Squirrel > Deploy.")


def status(home, files=None):
    files = selected_files(home) if files is None else files
    bad = False
    for name, source in files.items():
        dest = destination(home, name)
        ok = (ROOT / source).exists() and linked(dest, ROOT / source)
        print(f"{'OK' if ok else 'MISSING/CHANGED'} {dest}")
        bad |= not ok
    return int(bad)


def main():
    parser = argparse.ArgumentParser(description=__doc__, allow_abbrev=False)
    parser.add_argument("action", choices=("install", "status"))
    parser.add_argument("--home", type=Path, default=Path.home(), help="Alternate home for testing")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--force", action="store_true",
                        help="Delete conflicting configurations before installing links; no backups")
    parser.add_argument("--only", metavar="APP", help="Choose one of " + ", ".join(APPS))
    args = parser.parse_args()
    if args.only is not None and args.only not in APPS:
        parser.error(f"Unknown app: {args.only}. Choose: " + ", ".join(APPS))
    if args.action == "status" and (args.force or args.dry_run):
        parser.error("--force and --dry-run apply only to install")
    home = args.home.absolute()
    try:
        files = selected_files(home, args.only)
    except ValueError as error:
        parser.error(str(error))
    if args.action == "status":
        return status(home, files)
    if not args.dry_run:
        prepare(args.only)
    install(home, args.dry_run, files, force=args.force)
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError, subprocess.CalledProcessError, ValueError) as error:
        sys.exit(str(error))
