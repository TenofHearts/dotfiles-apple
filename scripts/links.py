#!/usr/bin/env python3
"""Idempotent configuration links; no third-party Python dependencies."""
import argparse
import os
import shutil
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
GHOSTTY_DIR = "Library/Application Support/com.mitchellh.ghostty"
FILES = {
    ".config/freerdp/sdl-freerdp.json": "config/freerdp/sdl-freerdp.json",
    ".config/freerdp/connection.rdp.example": "config/freerdp/connection.rdp.example",
    ".config/freerdp/rdp.zsh": "config/freerdp/rdp.zsh",
    ".config/skhd/skhdrc": "config/skhd/skhdrc",
    ".config/skhd/apps": "config/skhd/apps",
    ".config/skhd/wm": "config/aerospace/skhdrc",
    ".config/sketchybar": "config/sketchybar",
    ".config/aerospace/aerospace.toml": "config/aerospace/aerospace.toml",
    ".config/aerospace/help.html": "config/aerospace/help.html",
    ".config/omniwm/settings.shared.luau": "config/omniwm/settings.shared.luau",
    ".config/omniwm/settings.luau": "config/omniwm/settings.luau",
    ".config/omniwm/shell/default/lib/look.luau": "config/omniwm/shell/lib/look.luau",
    ".config/omniwm/shell/default/shell.luau": "config/omniwm/shell/shell.luau",
    ".config/omniwm/shell/default/widgets/wm-mode": "config/omniwm/shell/widgets/wm-mode",
    ".config/omniwm/shell/default/widgets/wm-layout": "config/omniwm/shell/widgets/wm-layout",
    ".config/omniwm/shell/default/widgets/wm-spacing": "config/omniwm/shell/widgets/wm-spacing",
    ".config/omniwm/init.luau": "config/omniwm/init.luau",
    ".config/omniwm/help.html": "config/omniwm/help.html",
    ".config/wm/wm.sh": "config/wm/scripts/wm.sh",
    ".config/wm/wm-config.lua": "config/wm/scripts/wm-config.lua",
    ".config/wm/backend": "config/wm/aerospace",
    ".zprofile": "config/zsh/.zprofile",
    ".zshrc": "config/zsh/.zshrc",
    ".config/oh-my-posh/theme.omp.json": "config/oh-my-posh/theme.omp.json",
    ".config/cowsay/stegosaurus_and_cat.cow": "config/cowsay/stegosaurus_and_cat.cow",
    f"{GHOSTTY_DIR}/config.ghostty": "config/tty/ghostty/config.ghostty",
    f"{GHOSTTY_DIR}/cursor_tail.glsl": "config/tty/ghostty/cursor_tail.glsl",
    ".config/kitty/kitty.conf": "config/tty/kitty/kitty.conf",
    "Library/Application Support/Code/User/keybindings.json": "config/vscode/keybindings.json",
    ".gitconfig": "config/git/.gitconfig",
    ".gitignore_global": "config/git/.gitignore_global",
    ".Brewfile": "Brewfile",
    ".config/nvim": "config/nvim",
    ".tmux.conf": "config/tmux/.tmux.conf",
    ".config/opencode/dotfiles.config.json": "config/ai/opencode/dotfiles.config.json",
    ".config/opencode/personal-instructions.md": "config/ai/opencode/personal-instructions.md",
    ".config/opencode/cli.json": "config/ai/opencode/cli.json",
    ".codex/cx.py": "config/ai/codex/cx.py",
    ".codex/dotfiles.config.toml": "config/ai/codex/dotfiles.config.toml",
    ".config/karabiner": "config/karabiner",
    "Library/Keyboard Layouts/QWERTY no option.keylayout": "config/keyboard-layouts/QWERTY no option.keylayout",
}
for source in sorted((ROOT / "config/rime").glob("*.custom.yaml")):
    FILES[f"Library/Rime/{source.name}"] = str(source.relative_to(ROOT))


def exists(path):
    return os.path.lexists(path)


def linked(dest, source):
    return dest.is_symlink() and dest.resolve() == source.resolve()


def app_for_source(source):
    if source == "Brewfile":
        return "homebrew"
    parts = source.split("/")
    return parts[2] if parts[1] in ("ai", "tty") else parts[1]


APPS = sorted({app_for_source(source) for source in FILES.values()})


def selected_files(only=None):
    if only is not None and only not in APPS:
        raise ValueError(f"Unknown app: {only}")
    return {name: source for name, source in FILES.items()
            if only is None or app_for_source(source) == only}


def install(home, dry_run, files=None, force=False):
    files = FILES if files is None else files
    pending = []
    for name, src in files.items():
        dest, source = home / name, ROOT / src
        if not linked(dest, source):
            # Migrate only the previous checkout-owned WM helper links.
            legacy = (src in {"config/wm/scripts/wm.sh", "config/wm/scripts/wm-config.lua"}
                      and linked(dest, ROOT / "scripts" / source.name))
            if exists(dest) and not force and not legacy:
                print(f"Skip existing configuration: {dest} (use --force to replace)")
                continue
            pending.append((dest, source))
    # Never follow a parent directory link into an unrelated checkout.
    for dest, source in pending:
        if not source.exists():
            # install.sh seeds these before linking, but a dry run never generates files.
            generated = source.relative_to(ROOT).as_posix() in {
                "config/aerospace/aerospace.toml", "config/omniwm/settings.luau",
            }
            if not (dry_run and generated):
                raise RuntimeError(f"Missing source: {source}")
    for dest, _ in pending:
        for parent in dest.parents:
            if parent == home:
                break
            if parent.is_symlink():
                raise RuntimeError(f"Symlinked parent needs manual review: {parent}")
    if not pending:
        print("No configuration links to install.")
        return
    for dest, source in pending:
        print(f"{'Replace and link' if exists(dest) else 'Link'} {dest} -> {source}")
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
        if dest.is_symlink():
            dest.unlink()
        elif dest.is_dir():
            shutil.rmtree(dest)
        elif exists(dest):
            dest.unlink()
        dest.symlink_to(os.path.relpath(source, dest.parent.resolve()), target_is_directory=source.is_dir())
    if ".config/karabiner" in files:
        print("Restart Karabiner.")
    if any(name.startswith("Library/Rime/") for name in files):
        print("Use Squirrel > Deploy.")


def status(home, files=None):
    files = FILES if files is None else files
    bad = False
    for name, source in files.items():
        ok = linked(home / name, ROOT / source)
        print(f"{'OK' if ok else 'MISSING/CHANGED'} {home / name}")
        bad |= not ok
    return int(bad)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("install", "status", "select-wm"))
    parser.add_argument("--wm", choices=("aerospace", "omniwm"), help="Window manager backend; defaults to the installed selection, then aerospace")
    parser.add_argument("--home", type=Path, default=Path.home(), help="Alternate home for testing")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--force", action="store_true",
                        help="Delete conflicting configurations before installing links; no backups")
    parser.add_argument("--only", choices=APPS,
                        help="Install or inspect only the selected app configuration")
    args = parser.parse_args()
    if args.only and args.action not in ("install", "status"):
        parser.error("--only applies to install and status")
    if args.only and args.wm:
        parser.error("--only cannot be combined with --wm")
    if args.force and args.action != "install":
        parser.error("--force applies only to install")
    home = args.home.absolute()
    if args.only in (None, "skhd", "wm"):
        backend = args.wm
        selected = home / ".config/wm/backend"
        if backend is None:
            backend = selected.read_text().strip() if selected.is_file() else "aerospace"
        if backend not in ("aerospace", "omniwm"):
            parser.error(f"Unknown installed backend: {backend!r}")
        FILES[".config/wm/backend"] = f"config/wm/{backend}"
        FILES[".config/skhd/wm"] = f"config/{backend}/skhdrc"
    if args.action == "install":
        install(home, args.dry_run, selected_files(args.only), force=args.force)
    elif args.action == "select-wm":
        if not args.wm:
            parser.error("select-wm requires --wm aerospace|omniwm")
        install(home, args.dry_run, {name: FILES[name] for name in
                                  (".config/wm/backend", ".config/skhd/skhdrc",
                                   ".config/skhd/apps", ".config/skhd/wm")}, force=True)
    elif args.action == "status":
        return status(home, selected_files(args.only))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError) as error:
        sys.exit(str(error))
