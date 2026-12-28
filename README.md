# github-easier

Small git commands for bash, zsh and Oh My Zsh.

| Command | What it does |
| --- | --- |
| `gfa` | Fetch all remotes |
| `gpl` | Pull |
| `gps` | Push all branches |
| `gcg` | Commit all changes with an AI-written Conventional Commits message |

Inside a repo, each command works on that repo. In a folder of repos, it works
on every repo directly inside it.

## Install

Clone it somewhere permanent and run the installer. It detects your shell:

```bash
git clone https://github.com/premier213/github-easier.git ~/.github-easier
bash ~/.github-easier/install.sh
```

Then open a new terminal. To choose the shell yourself, add `bash`, `zsh` or
`omz` after `install.sh`.

**Oh My Zsh by hand:** clone into the plugins folder, then add `github-easier`
to `plugins=(...)` in `~/.zshrc`, after `git`:

```bash
git clone https://github.com/premier213/github-easier.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/github-easier
```

**Update:** run `git pull` in the cloned folder.

**Remove:** delete the `github-easier` lines from `~/.zshrc` or `~/.bashrc`,
then the cloned folder.

## gcg

| Command | What it does |
| --- | --- |
| `gcg` | Show each message and ask before committing |
| `gcg -y` | Commit without asking |
| `gcg -n` | Only show the messages |
| `gcg -p agy` | Use another AI provider for this run |

It makes one commit per repo, checks the message format itself, and never
pushes. It skips repos that are mid-merge, not on a branch, or have changed
files that look like secrets, such as `.env`. **Your diffs are sent to the AI
provider.**

It needs git 2.31 or newer and one AI command you are signed in to:

- `claude`: `claude auth login`
- `agy` (Antigravity) and `jq`: `agy login`

Settings, as environment variables:

| Variable | Default | Meaning |
| --- | --- | --- |
| `GCG_PROVIDER` | `claude` | AI provider |
| `GCG_CLAUDE_MODEL` | `haiku` | Claude model |
| `GCG_CLAUDE_ENV` | off | `1` uses your `ANTHROPIC_*` variables and Claude user settings (an API key or gateway) instead of the normal login |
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
in `VERSION`, commit it, and tag that commit `v<number>`. `gcg --version` shows
the installed version.
