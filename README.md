# macOS dotfiles

This repository sets up my macOS shell, development tools, keyboard, window managers, and Chinese input. The settings live in [config/](config/). I share the [terminal](config/tty), [tmux](config/tmux), [Neovim](config/nvim), [AI agent](config/ai), and [FreeRDP](config/freerdp) configurations with other machines as Git submodules.

## Usage

Clone the repository somewhere you intend to keep it. The installer creates symlinks back to this checkout.

```sh
git clone --recurse-submodules https://github.com/TenofHearts/dotfiles-apple.git
cd dotfiles-apple
```

On a new Mac, run `./scripts/bootstrap.sh` to install software and dependencies from the [Brewfile](Brewfile). Use `./scripts/bootstrap.sh --dry-run` to preview that step, or skip it if the dependencies are already installed.

```sh
./install.sh --dry-run           # Preview configuration links
./install.sh                     # Link the configurations
python3 scripts/links.py status  # Check the installed links
python3 -m unittest discover -s tests  # Check references between installed configs
```

To install just one component, use `./install.sh --only tmux`. Check it with `python3 scripts/links.py status --only tmux`. Run `./install.sh --help` for the full list of components.

Existing configurations are skipped by default. **`--force` replaces conflicting files, directories, or symlinks without a backup.** Back them up yourself before using it.

After installation, open a new shell. The shared Zsh configuration provides `cx` for Codex, `oc` for OpenCode, and `rdp` for remote connections when their configurations are installed. Keep credentials and saved connections local.

The `cx` launcher requires Python 3.11+ and passes shared preferences as command-line overrides. Codex saves model choices in your local `~/.codex/config.toml`.

### Window managers

Installation links both configurations and starts no services. A new installation defaults to AeroSpace. Reinstalling preserves the selection. Use the service script to start or switch managers.

```sh
./config/wm/scripts/wm-service.sh start
./config/wm/scripts/wm-service.sh switch omniwm
./config/wm/scripts/wm-service.sh switch aerospace
```

If you previously selected OmniWM, run `./install.sh --only skhd` once to migrate its old shortcut link. The installer’s `--wm` option and the `links.py select-wm` command have been removed.

See the [window manager notes](config/wm/README.md) for OmniWM settings and keyboard modes.
