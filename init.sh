# Load github-easier in bash or zsh:  source /path/to/github-easier/init.sh
if [ -n "${ZSH_VERSION:-}" ]; then
  eval '_ge_dir="${${(%):-%x}:A:h}"'
else
  _ge_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

case ":$PATH:" in
  *":$_ge_dir/bin:"*) ;;
  *) export PATH="$_ge_dir/bin:$PATH" ;;
esac

# Aliases win over commands, and Oh My Zsh's git plugin has a gfa alias.
for _ge_cmd in "$_ge_dir"/bin/*; do
  unalias "${_ge_cmd##*/}" 2>/dev/null || true
done
unset _ge_dir _ge_cmd
