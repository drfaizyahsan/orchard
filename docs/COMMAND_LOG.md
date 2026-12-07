# Command Log

Every shell command run for **orchard**, starting from setting up the GitHub connection, in order.

- **Who:** `owner` = run by @drfaizyahsan; `AI` = run by Claude Code with the owner's approval.
- **Result:** ✅ success · ❌ failed · ℹ️ check only (changes nothing)
- Secrets and tokens are never logged. Personal data is left out of results.

## 2026-12-06

### GitHub CLI setup and sign-in

| # | Who | Command | Purpose | Result |
|---|---|---|---|---|
| 1 | AI | `which gh && gh auth status` | Check whether `gh` was installed and signed in | ❌ `gh` not installed |
| 2 | owner | `brew install gh && gh auth login` | Install the GitHub CLI and sign in through the browser (one-time code) | ✅ Signed in as `drfaizyahsan`, HTTPS; permissions: `repo`, `read:org`, `gist` |
| 3 | AI | `gh auth status` | Check the sign-in | ℹ️ Signed in |
| 4 | AI | `gh repo view drfaizyahsan/orchard --json name,visibility` | Check whether the repo already existed | ℹ️ Didn't exist |
| 5 | owner | `gh auth refresh -s workflow` | Add the `workflow` permission, needed to push GitHub Actions files | ❌ `--hostname required when not running interactively` |
| 6 | owner | `gh auth refresh -h github.com -s workflow -c` | Same, naming the host; one-time code copied to clipboard | ✅ |
| 7 | AI | `gh auth status \| grep -i scopes` | Check the new permission | ℹ️ Permissions now include `workflow` |

### Repo creation

| # | Who | Command | Purpose | Result |
|---|---|---|---|---|
| 8 | AI | `gh repo create drfaizyahsan/orchard --public --description "Production-grade agent SDK & federated AI platform: LangGraph, FastAPI, MCP, Redis, Kafka, pgvector, MLflow, React"` | Create the public repo, empty | ✅ https://github.com/drfaizyahsan/orchard |
| 9 | AI | `gh repo view drfaizyahsan/orchard --json name,visibility,url,description` | Check the repo | ℹ️ Public |

### Local folder setup

| # | Who | Command | Purpose | Result |
|---|---|---|---|---|
| 10 | AI | `ls -la orchard; git config --global user.name; git config --global user.email` | Check that the folder didn't already exist and that a git identity was set | ℹ️ No folder; identity set |
| 11 | AI | `mkdir -p orchard/docs && cd orchard && git init -b main -q && git remote add origin https://github.com/drfaizyahsan/orchard.git` | Create the local folder, set up git, link it to GitHub | ✅ |
| 12 | AI | `git status --short && wc -l docs/*.md` | List files waiting to be committed | ℹ️ 3 docs files |

### First commit and push

| # | Who | Command | Purpose | Result |
|---|---|---|---|---|
| 13 | AI | `git add docs && git commit -F -` (message: `docs: add project plan, architecture and AI log`) | First commit | ✅ `07dca94` |
| 14 | AI | `git push -u origin main` | Push to GitHub | ❌ `Invalid username or token`: git used an older saved login instead of the `gh` sign-in |
| 15 | AI | `git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push -u origin main` | Push using the `gh` sign-in **for this command only** (global git config unchanged) | ✅ `main` pushed and tracking `origin/main` |

## Known issues

- **Plain `git push` fails:** an older saved GitHub login is rejected. Workaround: command #15. Permanent fix, if the owner chooses: `gh auth setup-git`. It makes `gh` the login source for github.com in the global git config, which affects every repo on this Mac.
