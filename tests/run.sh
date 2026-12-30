#!/usr/bin/env bash
# Tests for github-easier. Uses fake AI commands and a temporary HOME.
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T="$(mktemp -d)"; [ -n "$T" ] || exit 1
export T
trap 'rm -rf "$T"' EXIT
unset ZSH ZSH_CUSTOM ZDOTDIR GCG_PROVIDER GCG_CLAUDE_MODEL GCG_CLAUDE_ENV GCG_AGY_MODEL GCG_AGY_COMMAND GCG_CODEX_MODEL
# Most tests commit all changes; the staged default has its own section.
export GCG_ALL=1
export HOME="$T/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$T/fake"
git config --global user.name Test
git config --global user.email test@example.com
git config --global init.defaultBranch main

pass=0 failed=0
ok() { # ok NAME COMMAND...
  local name="$1"; shift
  if "$@" > /dev/null 2>&1; then pass=$((pass + 1)); else failed=$((failed + 1)); echo "FAIL: $name"; fi
}
has() { [[ $out == *"$1"* ]]; }
repo() { git init -q "$1" && (cd "$1" && mkdir sub && echo a > a.txt && echo b > sub/b.txt && git add . && git commit -qm 'chore: init'); }
dirty() { (cd "$1" && echo two > a.txt && git add a.txt && echo three > a.txt && git mv sub/b.txt sub/c.txt && echo n > 'new file'); }
subject() { git -C "$1" log -1 --format=%s; }

cat > "$T/fake/claude" <<'F'
#!/usr/bin/env bash
echo call >> "$T/calls"; cat > "$T/prompt"; env | grep '^ANTHROPIC_' > "$T/env"
[ -z "$FAKE_FAIL" ] || { echo "login expired" >&2; exit 1; }
[ -z "$FAKE_STAGE" ] || git -C "$FAKE_STAGE" add -A
if [ -n "$FAKE_RETRY" ] && [ "$(wc -l < "$T/calls")" -eq 1 ]; then echo 'Bad message.'; else printf '%b\n' "${FAKE_MSG:-feat: add things}"; fi
F
cat > "$T/fake/agy" <<'F'
#!/usr/bin/env bash
cat > "$T/agy-in"; echo "wrapper banner"
echo '{"event":"init","init":{}}'
[ -z "$FAKE_FAIL" ] || { echo '{"event":"result","result":{"status":"ERROR","error":"quota exhausted"}}'; exit 1; }
echo '{"event":"result","result":{"status":"SUCCESS","response":"fix: from agy\n"}}'
F
cat > "$T/fake/codex" <<'F'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$T/codex-args"; cat > "$T/codex-in"; echo "progress noise" >&2
[ -z "$FAKE_FAIL" ] || { echo "Not logged in" >&2; exit 1; }
echo 'fix: from codex'
F
cp "$T/fake/agy" "$T/fake/wrapper"
chmod +x "$T"/fake/*
export PATH="$root/bin:$T/fake:$PATH"

# Message format
cd "$T" && repo fmt && cd fmt || exit 1
check() { # check valid|invalid MESSAGE
  echo "$RANDOM$RANDOM" > a.txt; before="$(git rev-parse HEAD)"
  FAKE_MSG="$2" gcg -y > /dev/null 2>&1
  if [ "$(git rev-parse HEAD)" = "$before" ]; then got=invalid; else got=valid; fi
  ok "$1: $2" [ "$got" = "$1" ]
}
for m in 'feat(api): add x' 'feat!: drop x' 'fix: a\n\nbody' 'docs: say café' '```\nfix: fenced\n```'; do check valid "$m"; done
for m in 'feat: Add x' 'added x' 'feat: x.' 'Feat: x' 'wip: x' 'feat:x' 'feat: ' 'fix: a\nno blank' \
  "feat: $(printf 'a%.0s' {1..100})" "fix: a\n\n$(printf 'a%.0s' {1..101})"; do check invalid "$m"; done

# Staging stays as it was unless there is a commit
cd "$T" && repo one && dirty one && cd one || exit 1
before="$(git status --porcelain)"
unchanged() { [ "$(git status --porcelain)" = "$before" ]; }
gcg -n > /dev/null; ok "preview leaves staging" unchanged
printf '#!/bin/sh\nexit 1\n' > .git/hooks/commit-msg; chmod +x .git/hooks/commit-msg
gcg -y > /dev/null 2>&1; ok "failing hook leaves staging" unchanged
mv .git/hooks/commit-msg "$T/old-hook"
out="$(FAKE_FAIL=1 gcg -y 2>&1)"; ok "AI error is shown" has "login expired"; ok "AI error leaves staging" unchanged
: > "$T/calls"
(cd sub && ANTHROPIC_X=1 FAKE_RETRY=1 gcg -y > /dev/null)
ok "retries a bad message" [ "$(wc -l < "$T/calls")" -eq 2 ]
ok "tells the AI why" grep -q 'was rejected' "$T/prompt"
ok "hides ANTHROPIC_ variables" [ ! -s "$T/env" ]
ok "commits everything from a subfolder" [ -z "$(git status --porcelain)" ]
echo x > a.txt; ANTHROPIC_X=1 GCG_CLAUDE_ENV=1 gcg -y > /dev/null; ok "GCG_CLAUDE_ENV keeps them" grep -q ANTHROPIC_X "$T/env"

# Staged files only: the default
cd "$T" && repo staged && dirty staged && cd staged || exit 1
unset GCG_ALL
before="$(git status --porcelain)"
gcg -n > /dev/null; ok "staged: preview leaves staging" unchanged
ok "staged: the AI sees only staged changes" bash -c 'grep -q "+two" "$T/prompt" && ! grep -qE "three|new file" "$T/prompt"'
out="$(gcg -y)"; ok "staged: says what is left out" has "not staged: 2"
ok "staged: commits the staged part" [ "$(git show HEAD:a.txt)" = two ]
ok "staged: leaves the rest" [ "$(git status --porcelain)" = $' M a.txt\n?? "new file"' ]
before="$(git status --porcelain)"; head="$(git rev-parse HEAD)"
out="$(gcg -y)"; ok "nothing staged: hint" has "nothing is staged"; ok "nothing staged: no commit" [ "$(git rev-parse HEAD)" = "$head" ]
git add a.txt; before="$(git status --porcelain)"
printf '#!/bin/sh\nexit 1\n' > .git/hooks/commit-msg; chmod +x .git/hooks/commit-msg
gcg -y > /dev/null 2>&1; ok "staged: failing hook leaves staging" unchanged
mv .git/hooks/commit-msg "$T/old-hook2"
out="$(FAKE_STAGE="$PWD" gcg -y)"; ok "staging changed meanwhile: stops" has "changed meanwhile"
ok "staging changed meanwhile: kept" [ "$(git status --porcelain)" = $'M  a.txt\nA  "new file"' ]
echo later > later; GCG_ALL=1 gcg -s -y > /dev/null; ok "-s beats GCG_ALL" [ "$(git status --porcelain)" = '?? later' ]
gcg -a -y > /dev/null; ok "-a commits all changes" [ -z "$(git status --porcelain)" ]

# The question, on a real terminal (needs the Linux script command)
if script --version > /dev/null 2>&1; then
  answer() { # answer KEYS: change a file, run gcg, press KEYS; succeed if it committed
    head="$(git rev-parse HEAD)"; echo "$RANDOM$RANDOM" > a.txt; git add a.txt
    printf "$1" | script -qec gcg /dev/null > /dev/null 2>&1
    [ "$(git rev-parse HEAD)" != "$head" ]
  }
  refuse() { ! answer "$1"; }
  ok "Enter commits" answer '\n'
  ok "y commits" answer y
  ok "n does not commit" refuse n
  ok "another key does not commit" refuse x
fi
if command -v setsid > /dev/null; then
  head="$(git rev-parse HEAD)"; echo "$RANDOM$RANDOM" > a.txt; git add a.txt
  setsid -w gcg < /dev/null > /dev/null 2>&1
  ok "no terminal does not commit" [ "$(git rev-parse HEAD)" = "$head" ]
fi
export GCG_ALL=1
cd "$T/one" || exit 1

# Providers
if command -v jq > /dev/null; then
  echo '"q" \ naïve' > a.txt; gcg -p agy -y > /dev/null; ok "agy provider" [ "$(subject .)" = "fix: from agy" ]
  ok "agy input is one JSON line" [ "$(jq -r .event "$T/agy-in")" = user ]
  echo y > a.txt; out="$(FAKE_FAIL=1 gcg -p agy -y 2>&1)"; ok "agy error is shown" has "quota exhausted"
  GCG_AGY_COMMAND="wrapper cli" GCG_PROVIDER=agy gcg -y > /dev/null; ok "agy wrapper" [ -z "$(git status --porcelain)" ]
fi
echo codex-change > a.txt; gcg -p codex -y > /dev/null; ok "codex provider" [ "$(subject .)" = "fix: from codex" ]
ok "codex reads the diff from stdin" grep -q '+codex-change' "$T/codex-in"
ok "codex gets the instructions" grep -q 'developer_instructions=You write one git commit message' "$T/codex-args"
ok "codex has no shell" grep -qx 'features.shell_tool=false' "$T/codex-args"
ok "codex sandbox is read-only" grep -qx 'read-only' "$T/codex-args"
ok "codex picks its own model" bash -c '[ -s "$T/codex-args" ] && ! grep -qx -e --model "$T/codex-args"'
echo codex-model > a.txt; GCG_CODEX_MODEL=some-model gcg -p codex -n > /dev/null; ok "GCG_CODEX_MODEL" grep -qx some-model "$T/codex-args"
out="$(FAKE_FAIL=1 gcg -p codex -y 2>&1)"; ok "codex error is shown" has "Not logged in"
out="$(gcg -p nope 2>&1)"; ok "unknown provider" has "Unknown provider"
out="$(gcg -p ../common.sh 2>&1)"; ok "provider is not a path" has "Unknown provider"

# A folder of repos
mkdir "$T/many" && cd "$T/many" || exit 1
repo p; repo secret; repo merge; repo clean; git init -q new; mkdir plain
echo x > p/a.txt; echo x > new/x; echo A=1 > secret/.env
(cd merge && git switch -qc x && echo 1 > a.txt && git commit -qam 'fix: a' && git switch -q main && echo 2 > a.txt && git commit -qam 'fix: b' && git merge x) > /dev/null 2>&1
out="$(gcg -y 2>&1)"; code=$?
ok "commits p" [ "$(subject p)" = "feat: add things" ]
ok "commits a new repo" [ "$(subject new)" = "feat: add things" ]
ok "skips secrets" [ "$(subject secret)" = "chore: init" ]
ok "skips merges" [ "$(subject merge)" = "fix: b" ]
ok "reports a failure" [ "$code" -eq 1 ]
out="$(cd clean && gcg -y)"; ok "clean repo" has "Nothing to commit."

# gfa, gpl, gps
mkdir "$T/net" && cd "$T/net" || exit 1
for r in a b; do git init -q --bare "$T/$r.git"; repo "$r"; git -C "$r" remote add origin "$T/$r.git"; git -C "$r" push -qu origin main; done 2> /dev/null
git clone -q "$T/a.git" "$T/other"; (cd "$T/other" && echo z > z && git add . && git commit -qm 'feat: z' && git push -q)
gfa > /dev/null 2>&1; ok "gfa" [ "$(git -C a rev-parse origin/main)" = "$(git -C "$T/other" rev-parse HEAD)" ]
gpl > /dev/null 2>&1; ok "gpl" [ -f a/z ]
(cd b && echo z > z && git add . && git commit -qm 'feat: z'); gps > /dev/null 2>&1
ok "gps" [ "$(git -C "$T/b.git" rev-parse main)" = "$(git -C b rev-parse HEAD)" ]
# gps with a remote: b also has "lab"; a does not
git init -q --bare "$T/lab.git"; git -C b remote add lab "$T/lab.git"
at() { [ "$(git -C "$T/$1.git" rev-parse main 2> /dev/null)" = "$(git -C b rev-parse HEAD)" ]; }
behind() { ! at "$1"; }
change() { (cd b && echo "$RANDOM$RANDOM" > z && git commit -qam 'fix: z'); }
change; gps > /dev/null 2>&1; ok "gps: default remote" at b; ok "gps: only the default" behind lab
change; out="$(gps lab 2>&1)"; code=$?
ok "gps NAME: pushes there" at lab; ok "gps NAME: only there" behind b
ok "gps NAME: skips repos without it" has "Skipped a"; ok "gps NAME: exit code" [ "$code" -eq 0 ]
change; (cd b && gps all) > /dev/null 2>&1; ok "gps all: first remote" at b; ok "gps all: second remote" at lab
git init -q --bare b/typo; out="$(cd b && gps typo 2>&1)"; code=$?
ok "gps: unknown remote" has "No remote named 'typo'"; ok "gps: unknown remote exit code" [ "$code" -eq 1 ]
ok "gps: a name is never a path" [ -z "$(git -C b/typo for-each-ref)" ]; rm -rf b/typo
git -C b remote set-url origin "$T/missing"; change; out="$(cd b && gps all 2>&1)"; code=$?
ok "gps all: one failure does not stop the rest" at lab
ok "gps all: names the failed remote" has "Failed: b (origin)"; ok "gps all: exit code" [ "$code" -eq 1 ]
git -C b remote set-url origin "$T/b.git"
out="$(gps lab all 2>&1)"; code=$?; ok "gps: one remote at a time" [ "$code" -eq 1 ]
# gpl with a remote: each remote gets its own new commit
git -C b push -q --all origin; git -C b push -q --all lab
git clone -q "$T/b.git" "$T/b2"
theirs() { (cd "$T/b2" && git pull -q "$T/$1.git" main && echo "$1$RANDOM" > z && git commit -qam 'fix: theirs' && git push -q "$T/$1.git" main) > /dev/null 2>&1; }
theirs lab; gpl > /dev/null 2>&1; ok "gpl: only the default" behind lab
out="$(gpl lab 2>&1)"; code=$?; ok "gpl NAME: pulls from there" at lab
ok "gpl NAME: skips repos without it" has "Skipped a"; ok "gpl NAME: exit code" [ "$code" -eq 0 ]
git -C b push -q origin main; theirs b; theirs lab
(cd b && gpl all) > /dev/null 2>&1; ok "gpl all: pulls from every remote" at lab
ok "gpl all: has the default's commit" git -C b merge-base --is-ancestor "$(git -C "$T/b.git" rev-parse main)" HEAD
out="$(cd b && gpl typo 2>&1)"; ok "gpl: unknown remote" has "No remote named 'typo'"
git -C b switch -q --detach; out="$(cd b && gpl lab 2>&1)"; code=$?; git -C b switch -q main
ok "gpl NAME: needs a branch" has "not on a branch"; ok "gpl NAME: no branch, exit code" [ "$code" -eq 1 ]
git -C b remote remove lab
out="$(cd b && gfa 2>&1)"; ok "one repo runs once" [ "$(grep -c Fetching <<< "$out")" -eq 1 ]
git -C b remote set-url origin "$T/missing"; out="$(gfa 2>&1)"; code=$?
ok "gfa names the failed repo" has "Failed: b"; ok "gfa exit code" [ "$code" -ne 0 ]
out="$(gfa --version)"; ok "version" has "$(cat "$root/VERSION")"

# Installer: run it from stdin, as the curl command does, with a local repo
export PATH="${PATH#"$root/bin:"}"
git clone -q --bare "$root" "$T/src.git"
git clone -q "$T/src.git" "$T/work"
(cd "$root" && tar cf - --exclude=.git .) | (cd "$T/work" && tar xf - && git add -A && { git diff --cached --quiet || git commit -qm 'test: working tree'; } && git push -q origin HEAD)
export GITHUB_EASIER_REPO="$T/src.git"
install() { bash -s -- "$@" < "$root/install.sh"; }

install bash > /dev/null 2>&1; install bash > /dev/null 2>&1
ok "bash: added once" [ "$(cat "$HOME/.bashrc" "$HOME/.bash_profile" 2> /dev/null | grep -c init.sh)" -eq 1 ]
ok "bash: commands load" bash -c 'alias gfa=x; . "$HOME/.github-easier/init.sh"; ! alias gfa 2>/dev/null && [ "$(command -v gcg)" = "$HOME/.github-easier/bin/gcg" ]'
out="$("$HOME/.github-easier/bin/github-easier")"; ok "help" has "gcg -n"
(cd "$T/work" && echo 9.9.9 > VERSION && git commit -qam 'chore: release' && git push -q origin HEAD)
out="$("$HOME/.github-easier/bin/github-easier" update 2>&1)"; ok "update" has "9.9.9"
if command -v zsh > /dev/null; then
  export ZDOTDIR="$T/z1"; mkdir "$ZDOTDIR"
  SHELL=/bin/zsh install > /dev/null 2>&1; install zsh > /dev/null 2>&1
  ok "zsh: added once" [ "$(grep -c init.sh "$ZDOTDIR/.zshrc")" -eq 1 ]
  ok "zsh: commands load" zsh -ic '[[ $(whence gcg) == $HOME/.github-easier/bin/gcg ]]'
  # A small stand-in for Oh My Zsh, with the git plugin's gfa alias
  export ZDOTDIR="$T/z2" ZSH="$T/omz"; mkdir -p "$ZDOTDIR" "$ZSH/custom"
  cat > "$ZSH/oh-my-zsh.sh" <<'F'
alias gfa='git fetch --all'
for p in $plugins; do f=$ZSH/custom/plugins/$p/$p.plugin.zsh; [[ -f $f ]] && source $f; done
F
  printf 'plugins=(\n  git\n)\nsource $ZSH/oh-my-zsh.sh\n' > "$ZDOTDIR/.zshrc"
  SHELL=/bin/zsh install > /dev/null 2>&1; install omz > /dev/null 2>&1
  ok "omz: added once" [ "$(grep -c github-easier "$ZDOTDIR/.zshrc")" -eq 1 ]
  ok "omz: commands load" zsh -ic '[[ $(whence gfa) == $ZSH/custom/plugins/github-easier/bin/gfa && $(whence gcg) == $ZSH/custom/plugins/github-easier/bin/gcg ]]'
fi

echo "$pass passed, $failed failed"
[ "$failed" -eq 0 ]
