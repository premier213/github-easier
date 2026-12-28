#!/usr/bin/env bash
# Install or update github-easier for the current user. Safe to run again.
#
#   curl -fsSL https://raw.githubusercontent.com/premier213/github-easier/main/install.sh | bash
#
# It detects your shell. To choose, end the command with one of:
#   | bash -s -- omz      Oh My Zsh plugin
#   | bash -s -- zsh      plain zsh
#   | bash -s -- bash     bash
set -euo pipefail

repo="${GITHUB_EASIER_REPO:-https://github.com/premier213/github-easier.git}"
zshrc="${ZDOTDIR:-$HOME}/.zshrc"
omz="${ZSH:-$HOME/.oh-my-zsh}"
custom="${ZSH_CUSTOM:-$omz/custom}"

# Clone into folder $1, or update the clone that is there.
download() {
  if [ -e "$1/.git" ]; then
    git -C "$1" pull -q --ff-only
  elif [ -e "$1" ]; then
    echo "$1 exists but is not a github-easier clone. Move it away first." >&2
    exit 1
  else
    mkdir -p "$(dirname "$1")"
    git clone -q "$repo" "$1"
  fi
  echo "Installed github-easier $(cat "$1/VERSION") in $1"
}

# Add a source line to the shell startup file $1.
add_source() {
  local line='source "$HOME/.github-easier/init.sh"'
  if ! grep -qxF "$line" "$1" 2>/dev/null; then
    printf '\n# github-easier\n%s\n' "$line" >> "$1"
    echo "Added to $1"
  fi
}

add_plugin() {
  if grep -qE '^[^#]*github-easier' "$zshrc" 2>/dev/null; then
    return
  elif grep -qE '^[^#]*(source|\.)[[:space:]].*oh-my-zsh\.sh' "$zshrc" 2>/dev/null; then
    # The plugin list must be complete before Oh My Zsh is loaded.
    local new
    new="$(awk '!done && /^[^#]*(source|\.)[[:space:]].*oh-my-zsh\.sh/ { print "plugins+=(github-easier)"; done = 1 } { print }' "$zshrc")"
    cp "$zshrc" "$zshrc.before-github-easier"
    printf '%s\n' "$new" > "$zshrc"
    echo "Added to $zshrc (old copy: $zshrc.before-github-easier)"
  else
    echo "Now add github-easier to the plugins list in $zshrc."
  fi
}

# Everything runs from main, so a download that is cut off does nothing.
main() {
  local target="${1:-}"
  command -v git > /dev/null || { echo "Install git first." >&2; exit 1; }
  if [ -z "$target" ]; then
    case "${SHELL:-}" in
      */zsh) if [ -f "$omz/oh-my-zsh.sh" ]; then target=omz; else target=zsh; fi ;;
      */bash) target=bash ;;
      *) echo "Choose a shell: bash, zsh or omz" >&2; exit 1 ;;
    esac
  fi

  case "$target" in
    omz)
      [ -f "$omz/oh-my-zsh.sh" ] || { echo "Oh My Zsh was not found in $omz" >&2; exit 1; }
      download "$custom/plugins/github-easier"
      add_plugin
      ;;
    zsh)
      download "$HOME/.github-easier"
      add_source "$zshrc"
      ;;
    bash)
      download "$HOME/.github-easier"
      # macOS terminals open login shells, which skip .bashrc.
      if [ "$(uname -s)" = Darwin ]; then add_source "$HOME/.bash_profile"; else add_source "$HOME/.bashrc"; fi
      ;;
    *) echo "Unknown shell '$target'. Use bash, zsh or omz." >&2; exit 1 ;;
  esac
  echo "Open a new terminal, then run: github-easier help"
}

main "$@"
