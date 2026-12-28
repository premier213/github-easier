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

# ge_run_all LABEL GIT-ARGS... : run git in every repo at the same time.
ge_run_all() {
  local label="$1" repo i failed=0
  local pids=()
  shift
  ge_find_repos || return 1
  for repo in "${REPOS[@]}"; do
    echo "$label ${repo##*/}..."
    git -C "$repo" "$@" &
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
    '') ge_run_all "$label" "$@" ;;
    --version) ge_version ;;
    -h|--help) echo "$usage" ;;
    *) echo "$usage" >&2; return 1 ;;
  esac
}
