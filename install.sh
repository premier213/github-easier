#!/usr/bin/env bash
# Set up github-easier for the current user. Safe to run again.
# Usage: install.sh [bash | zsh | omz]   (default: detect from your shell)
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
zshrc="${ZDOTDIR:-$HOME}/.zshrc"
omz="${ZSH:-$HOME/.oh-my-zsh}"
custom="${ZSH_CUSTOM:-$omz/custom}"

target="${1:-}"
if [ -z "$target" ]; then
  case "${SHELL:-}" in
    */zsh) if [ -f "$omz/oh-my-zsh.sh" ]; then target=omz; else target=zsh; fi ;;
    */bash) target=bash ;;
    *) echo "Choose one: install.sh bash | zsh | omz" >&2; exit 1 ;;
  esac
fi

# Add a source line to the shell startup file $1.
add_source() {
  local line="source \"$root/init.sh\""
  if grep -qxF "$line" "$1" 2>/dev/null; then
    echo "Already in $1"
  else
    printf '\n# github-easier\n%s\n' "$line" >> "$1"
    echo "Added to $1"
  fi
}

case "$target" in
  bash)
    # macOS terminals open login shells, which skip .bashrc.
    if [ "$(uname -s)" = Darwin ]; then add_source "$HOME/.bash_profile"; else add_source "$HOME/.bashrc"; fi
    ;;
  zsh) add_source "$zshrc" ;;
  omz)
    [ -f "$omz/oh-my-zsh.sh" ] || { echo "Oh My Zsh was not found in $omz" >&2; exit 1; }
    link="$custom/plugins/github-easier"
    if [ ! -e "$link" ]; then
      mkdir -p "$custom/plugins"
      ln -s "$root" "$link"
      echo "Linked $link"
    fi
    if grep -qE '^[^#]*github-easier' "$zshrc" 2>/dev/null; then
      echo "Already in $zshrc"
    elif grep -qE '^[^#]*(source|\.)[[:space:]].*oh-my-zsh\.sh' "$zshrc" 2>/dev/null; then
      # The plugin list must be complete before Oh My Zsh is loaded.
      new="$(awk '!done && /^[^#]*(source|\.)[[:space:]].*oh-my-zsh\.sh/ { print "plugins+=(github-easier)"; done = 1 } { print }' "$zshrc")"
      cp "$zshrc" "$zshrc.before-github-easier"
      printf '%s\n' "$new" > "$zshrc"
      echo "Added to $zshrc (old copy: $zshrc.before-github-easier)"
    else
      echo "Add github-easier to the plugins list in $zshrc yourself." >&2
      exit 1
    fi
    ;;
  *) echo "Usage: install.sh [bash | zsh | omz]" >&2; exit 1 ;;
esac

if [ "$target" = bash ]; then echo "Now run: exec bash"; else echo "Now run: exec zsh"; fi
