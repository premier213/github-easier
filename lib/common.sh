# Shared by the commands in bin/. Works with bash 3.2 (macOS) and newer.

GE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

ge_version() { echo "github-easier $(cat "$GE_ROOT/VERSION")"; }

# Set REPOS to the current repo, or to the repos directly inside this folder.
ge_find_repos() {
  local root dir
  REPOS=()
  if root="$(git rev-parse --show-toplevel 2>/dev/null)"; then
    REPOS=("$root")
    return 0
  fi
  for dir in */; do
    [ -e "${dir}.git" ] && REPOS+=("$PWD/${dir%/}")
  done
  [ "${#REPOS[@]}" -gt 0 ] || { echo "No git repo here." >&2; return 1; }
}

# ge_run_all LABEL COMMAND... : run a command in every repo at the same time.
ge_run_all() {
  local label="$1" repo i failed=0
  local pids=()
  shift
  ge_find_repos || return 1
  for repo in "${REPOS[@]}"; do
    echo "$label ${repo##*/}..."
    (cd "$repo" && "$@") &
    pids+=("$!")
  done
  for i in "${!pids[@]}"; do
    wait "${pids[$i]}" || { echo "Failed: ${REPOS[$i]##*/}" >&2; failed=1; }
  done
  return "$failed"
}

# ge_simple_command USAGE LABEL ARG GIT-ARGS... : a whole gfa-style command.
ge_simple_command() {
  local usage="$1" label="$2" arg="$3"
  shift 3
  case "$arg" in
    '') ge_run_all "$label" git "$@" ;;
    --version) ge_version ;;
    -h|--help) echo "$usage" ;;
    *) echo "$usage" >&2; return 1 ;;
  esac
}

# ge_remote_command USAGE LABEL FUNCTION ARGS... : a whole gps-style command.
# FUNCTION runs in each repo. It gets a remote's name, or nothing for the default.
ge_remote_command() {
  local usage="$1" label="$2" fn="$3" repo
  shift 3
  [ $# -le 1 ] || { echo "$usage" >&2; return 1; }
  case "${1:-}" in
    '') ge_run_all "$label" "$fn"; return ;;
    --version) ge_version; return ;;
    -h|--help) echo "$usage"; return ;;
    -*) echo "$usage" >&2; return 1 ;;
  esac
  ge_find_repos || return 1
  for repo in "${REPOS[@]}"; do
    if [ -n "$(cd "$repo" && ge_match_remotes "$1")" ]; then
      ge_run_all "$label" ge_each_remote "$1" "$fn"
      return
    fi
  done
  if [ "$1" = all ]; then echo "No remotes here." >&2; else echo "No remote named '$1' here." >&2; fi
  return 1
}

# Print the remotes of this repo that match a name, or all of them for "all".
# git takes an unknown name for a path, so never pass one on unchecked.
ge_match_remotes() {
  if [ "$1" = all ]; then git remote; else git remote | grep -Fx -e "$1"; fi
}

# ge_each_remote NAME FUNCTION: run FUNCTION for the matching remotes of this repo.
ge_each_remote() {
  local remote remotes failed=0
  remotes="$(ge_match_remotes "$1")"
  [ -n "$remotes" ] || { echo "Skipped ${PWD##*/}: it has no such remote."; return 0; }
  for remote in $remotes; do
    "$2" "$remote" || { echo "Failed: ${PWD##*/} ($remote)" >&2; failed=1; }
  done
  return "$failed"
}
