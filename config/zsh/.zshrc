# Adapted from TenofHearts/dotfiles for macOS.
typeset -U PATH path
[[ -d "$HOME/.local/bin" ]] && path=("$HOME/.local/bin" $path)
# Also support non-login terminal shells; keep rustup's proxies ahead of system tools.
[[ ! -d "${HOMEBREW_PREFIX:-/opt/homebrew}/opt/rustup/bin" ]] ||
  path=("${HOMEBREW_PREFIX:-/opt/homebrew}/opt/rustup/bin" $path)
[[ ! -d "${CARGO_HOME:-$HOME/.cargo}/bin" ]] ||
  path=("${CARGO_HOME:-$HOME/.cargo}/bin" $path)

# Attach terminal shells to a shared session; leave scripts, nested shells,
# existing multiplexers, and editor terminals alone. Finish shell setup after
# tmux detaches or exits (or if it fails to start).
if [[ -o interactive && -t 0 && -t 1 && -t 2 &&
      $SHLVL == 1 && $ZSH_SUBSHELL == 0 && -z ${ZSH_EXECUTION_STRING:-} &&
      -z ${TMUX:-} && -z ${STY:-} &&
      -z ${EMACS:-} && -z ${INSIDE_EMACS:-} &&
      ${TERM:-dumb} != (dumb|emacs) && ${TERM_PROGRAM:-} != vscode &&
      ${DOTFILES_TMUX:-1} == 1 ]] && (( $+commands[tmux] )); then
  command tmux new-session -A -s main
fi

HISTFILE=${ZDOTDIR:-$HOME}/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt APPEND_HISTORY SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE
setopt AUTO_CD INTERACTIVE_COMMENTS
autoload -Uz compinit
compinit
# Vi command-line editing: Esc enters normal mode; i returns to insert mode.
bindkey -v
# Hundredths of a second; keep Esc responsive while allowing escape sequences.
KEYTIMEOUT=10
zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' menu select=long
zstyle ':completion:*' list-prompt '%SAt %p: Hit TAB for more, or the character to insert%s'
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' select-prompt '%SScrolling active: current selection at %p%s'
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,pcpu,tty,time,comm'

autoload -Uz colors
colors
PROMPT='%F{green}%n@%m%f %F{blue}%~%f %# '
export CLICOLOR=1
alias ll='ls -lAhG'
alias la='ls -AlG'
alias l='ls -CFG'
alias cls='clear'

# Keep model choices and other Codex edits in the local config.
unalias cx 2>/dev/null || true
cx() {
    command python3 "$HOME/.codex/cx.py" "$@"
}

alias oc='OPENCODE_CONFIG_CONTENT="$(cat ~/.config/opencode/dotfiles.config.json)" opencode --standalone'

if (( $+commands[git] )); then
  alias g='git'
  alias ga='git add'
  alias gc='git commit'
  alias gca='git commit -a'
  alias gpu='git push'
  alias gpl='git pull'
  alias glg='git log --graph --decorate'
fi

if (( $+commands[uv] )); then
  eval "$(uv generate-shell-completion zsh)"
  (( $+commands[uvx] )) && eval "$(uvx --generate-shell-completion zsh)"
  alias uva='uv add'
  alias uvr='uv run'
  uvac() {
    if [[ -r .venv/bin/activate ]]; then
      source .venv/bin/activate
    else
      print -u2 -- 'No readable .venv/bin/activate in the current directory.'
      return 1
    fi
  }
  # --bare avoids generating main.py, without deleting any existing files.
  uvi() { uv init --bare --no-readme --vcs none "$@"; }
fi

if (( $+commands[cargo] )); then
  alias cg='cargo'
  alias cgi='cargo init --vcs none'
  alias cgn='cargo new --vcs none'
  alias cgb='cargo build'
  alias cgbr='cargo build --release'
  alias cgr='cargo run'
  alias cgrr='cargo run --release'
  alias cga='cargo add'
fi

# On macOS, gcc/g++ normally invoke Apple Clang. Prefer GNU GCC when installed.
# Discover the version so aliases continue to work after Homebrew upgrades.
if [[ $OSTYPE == darwin* ]]; then
  _dotfiles_gcc_version=0
  for _dotfiles_gcc in "${HOMEBREW_PREFIX:-/opt/homebrew}"/bin/gcc-<->(N); do
    _dotfiles_gcc_candidate=${_dotfiles_gcc##*-}
    if (( _dotfiles_gcc_candidate > _dotfiles_gcc_version )); then
      _dotfiles_gcc_version=$_dotfiles_gcc_candidate
      alias gcc="$_dotfiles_gcc"
      alias g++="${_dotfiles_gcc%gcc-*}g++-$_dotfiles_gcc_version"
    fi
  done
  unset _dotfiles_gcc _dotfiles_gcc_candidate _dotfiles_gcc_version
fi

if (( $+commands[nvim] )); then
  export EDITOR=nvim
  export VISUAL=nvim
else
  export EDITOR=vim
  export VISUAL=vim
fi
export HOMEBREW_BUNDLE_FILE="$HOME/.Brewfile"

# Local proxy, matching the original setup. Override in ~/.zshrc.local.
# export http_proxy=http://127.0.0.1:7897
# export https_proxy=http://127.0.0.1:7897
# export all_proxy=http://127.0.0.1:7897

if (( $+commands[oh-my-posh] )) && [[ -r ~/.config/oh-my-posh/theme.omp.json ]]; then
  export VIRTUAL_ENV_DISABLE_PROMPT=1
  eval "$(oh-my-posh init zsh --config "$HOME/.config/oh-my-posh/theme.omp.json")"
fi

_dotfiles_brew_prefix=${HOMEBREW_PREFIX:-/opt/homebrew}
[[ -d $_dotfiles_brew_prefix ]] || _dotfiles_brew_prefix=/usr/local
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh --cmd j)"
fi
if (( $+commands[rbenv] )); then
  eval "$(rbenv init - --no-rehash zsh)"
fi
if [[ -r $_dotfiles_brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source "$_dotfiles_brew_prefix/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
fi

# FreeRDP shortcuts; local settings below can override RDP_FLAGS.
export RDP_BIN="${RDP_BIN:-sdl-freerdp}"
if whence -p -- "$RDP_BIN" >/dev/null &&
   [[ -r ${XDG_CONFIG_HOME:-$HOME/.config}/freerdp/rdp.zsh ]]; then
  source "${XDG_CONFIG_HOME:-$HOME/.config}/freerdp/rdp.zsh"
fi

[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local

# Display the original welcome artwork only in an interactive terminal.
if [[ -o interactive && -t 1 && ${DOTFILES_WELCOME:-1} == 1 ]] &&
   (( $+commands[fortune] && $+commands[cowsay] )) &&
   [[ -r ~/.config/cowsay/stegosaurus_and_cat.cow ]]; then
  _dotfiles_lolcat=${commands[lolcat]:-}
  if [[ $_dotfiles_lolcat == "${${RBENV_ROOT:-$HOME/.rbenv}%/}/shims/lolcat" ]] &&
     (( $+commands[rbenv] )); then
    # Resolve the rbenv shim so project-local .ruby-version files without
    # lolcat fall back cleanly instead of printing an rbenv error.
    if ! _dotfiles_lolcat=$(command rbenv which lolcat 2>/dev/null); then
      _dotfiles_lolcat_version=$(command rbenv global 2>/dev/null | head -n 1)
      if [[ -z $_dotfiles_lolcat_version || $_dotfiles_lolcat_version == system ]] ||
         ! _dotfiles_lolcat=$(RBENV_VERSION=$_dotfiles_lolcat_version command rbenv which lolcat 2>/dev/null); then
        _dotfiles_lolcat_version=$(command rbenv whence lolcat 2>/dev/null | head -n 1)
        if [[ -n $_dotfiles_lolcat_version ]]; then
          _dotfiles_lolcat=$(RBENV_VERSION=$_dotfiles_lolcat_version command rbenv which lolcat 2>/dev/null) || _dotfiles_lolcat=
        else
          _dotfiles_lolcat=
        fi
      fi
      unset _dotfiles_lolcat_version
    fi
  fi
  if [[ -n $_dotfiles_lolcat ]]; then
    fortune | cowsay -f "$HOME/.config/cowsay/stegosaurus_and_cat.cow" | "$_dotfiles_lolcat"
  else
    fortune | cowsay -f "$HOME/.config/cowsay/stegosaurus_and_cat.cow"
  fi
  unset _dotfiles_lolcat
fi

# Highlighting must be loaded after widgets and other plugins.
if [[ -r $_dotfiles_brew_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source "$_dotfiles_brew_prefix/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"
  ZSH_HIGHLIGHT_STYLES[builtin]='fg=114'
  ZSH_HIGHLIGHT_STYLES[command]='fg=114'
  ZSH_HIGHLIGHT_STYLES[path]='fg=182'
  ZSH_HIGHLIGHT_STYLES[alias]='fg=114'
  ZSH_HIGHLIGHT_STYLES[function]='fg=067'
  ZSH_HIGHLIGHT_STYLES[precommand]='fg=035,bold'
fi
unset _dotfiles_brew_prefix

# fnm
FNM_PATH="/opt/homebrew/opt/fnm/bin"
if [ -d "$FNM_PATH" ]; then
  eval "$(fnm env --shell zsh)"
fi

# aerospace
alias as='aerospace'

# fzf
source <(fzf --zsh)
