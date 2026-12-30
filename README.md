# github-easier

Small git commands for bash, zsh and Oh My Zsh.

| Command | What it does |
| --- | --- |
| `gfa` | Fetch all remotes |
| `gpl` | Pull from the default remote |
| `gps` | Push all branches to the default remote |
| `gcg` | Commit the staged files with an AI-written Conventional Commits message |

Inside a repo, each command works on that repo. In a folder of repos, it works
on every repo directly inside it.

## Install

One command. It detects bash, zsh or Oh My Zsh:

```bash
curl -fsSL https://raw.githubusercontent.com/premier213/github-easier/main/install.sh | bash
```

Then open a new terminal and run `github-easier help`.

To choose the shell yourself, end the command with `| bash -s -- omz`,
`| bash -s -- zsh` or `| bash -s -- bash`.

### Oh My Zsh, by hand

1. Clone it into the plugins folder:

   ```bash
   git clone https://github.com/premier213/github-easier.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/github-easier
   ```

2. Add it to the list in `~/.zshrc`, after `git`:

   ```zsh
   plugins=(git github-easier)
   ```

3. Open a new terminal.

### Update

```bash
github-easier update
```

### Remove

Delete the `github-easier` lines from `~/.zshrc` or `~/.bashrc`, then the
folder: `~/.oh-my-zsh/custom/plugins/github-easier` for Oh My Zsh, or
`~/.github-easier` for plain bash and zsh.

## Use

Fetch every repo in a folder, then pull them:

```bash
cd ~/projects
gfa
gpl
```

`gpl` and `gps` use each repo's default remote. Name another remote, or use
`all` for every remote:

```bash
gps gitlab
gpl gitlab
gps all
```

In a folder of repos, a repo without that remote is skipped. With a name or
`all`, `gpl` pulls the current branch from each remote.

Commit your work in one repo, then push it:

```bash
cd ~/projects/my-app
git add calc.py
gcg
gps
```

`gcg` shows the message and asks. Press Enter or `y` to commit, any other key to stop:

```text
== my-app
Branch: develop
A	calc.py
Writing message...

    feat(calc): add add function

Commit to develop? [Y/n]
```

## gcg

| Command | What it does |
| --- | --- |
| `gcg` | Commit the staged files: show the message and ask first |
| `gcg -a` | Commit all changes, staged or not, including new files |
| `gcg -y` | Commit without asking |
| `gcg -n` | Only show the messages |
| `gcg -p codex` | Use another AI provider for this run: `claude`, `codex` or `agy` |

It makes one commit per repo, checks the message format itself, and never
pushes. It skips repos that are mid-merge, not on a branch, or have changed
files that look like secrets, such as `.env`. **Your diffs are sent to the AI
provider.**

It needs git 2.31 or newer and one AI command you are signed in to:

- `claude`: `claude auth login`
- `codex`: `codex login`
- `agy` (Antigravity) and `jq`: `agy login`

### Settings

Export these in `~/.zshrc` or `~/.bashrc`:

| Variable | Default | Meaning |
| --- | --- | --- |
| `GCG_ALL` | `0` | `1` makes `gcg` commit all changes by default; `gcg -s` then commits only the staged files |
| `GCG_PROVIDER` | `claude` | AI provider: `claude`, `codex` or `agy` |
| `GCG_CLAUDE_MODEL` | `haiku` | Claude model |
| `GCG_CLAUDE_ENV` | off | `1` uses your `ANTHROPIC_*` variables and Claude user settings (an API key or gateway) instead of the normal login |
| `GCG_CODEX_MODEL` | Codex's own | Codex model; `~/.codex/config.toml` is not read |
| `GCG_AGY_MODEL` | agy's own | Antigravity model; list them with `agy models` |
| `GCG_AGY_COMMAND` | `agy` | Command that starts Antigravity, such as a wrapper |

### Add an AI provider

Add a file `lib/ai/<name>`. gcg runs it with bash in an empty folder:

- With `--check`, exit non-zero with a message if something is not installed.
- Otherwise `$1` holds the instructions and stdin the changes. Print the commit
  message, and exit non-zero on failure.

The changes are untrusted text, so keep the AI's tools off.

## Develop

Every executable file in `bin/` becomes a command. Run the tests with
`bash tests/run.sh`; they use fake AI commands and temporary folders.

**Versions** follow [SemVer](https://semver.org). To release, set the new number
in `VERSION`, commit it, and tag that commit `v<number>`. `github-easier version`
shows the installed version.
