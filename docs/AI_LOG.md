# AI Log

A running record of AI-assisted work on **orchard**: what was asked, what was decided, what the AI did, and what a human approved.

- **AI assistant:** Claude Code (Claude Opus 5.5)
- **Human owner:** @drfaizyahsan. Every decision below was approved by the owner before it was carried out.
- **Rules for this log:** newest entries at the bottom; one entry per working session or milestone; record decisions *and* the reasons for them; never record secrets, tokens or personal data.

## Entry template

```markdown
### YYYY-MM-DD: <short title>
**Asked:** what the owner requested
**Decided:** decisions made, with reasons
**AI did:** actions taken (files, commands, repos touched)
**Approved by owner:** what was explicitly approved
**Next:** open items
```

---

### 2026-12-06: Project kickoff, requirements and stack

**Asked:** Start a GitHub portfolio project that demonstrates a job description for a GenAI/backend developer on an enterprise **agent SDK and federated AI platform** (shared context, routing, guardrails, pluggable components; Python agent services plus React integration).

**Decided:**
- **Goal:** a repo a hiring manager can skim in 5 minutes and conclude "this person can contribute in week one": a small version of an enterprise agent platform.
- **Success criteria:** every JD bullet maps to code; one-command startup; runs with no API keys (stand-in model); pluggable router, guardrails, memory and tools; `create-agent` scaffolding; live-streaming React UI; CI with tests, types, lint and evals; README, architecture diagram and decision records.
- **Out of scope:** platform strategy, multi-cloud deployment, real authentication.
- **Stack:** Python, uv, FastAPI, Pydantic, LangGraph, MCP SDK, Typer, Redis, Kafka (KRaft mode, aiokafka, Kafbat UI), Postgres with pgvector, MLflow, OpenTelemetry with the Grafana stack, React, TypeScript, Vite, Tailwind, Docker Compose, GitHub Actions.
- **Redis and Kafka** were added at the owner's request: Redis for short-term memory, rate limits and the router cache; Kafka for the event backbone, background jobs and analytics.
- **Postgres with pgvector** was chosen over SQLite for long-term semantic memory, because it looks more enterprise.
- **Datadog alternative:** OpenTelemetry sending to the Grafana stack; switching to Datadog is a configuration change only.
- **Amplitude alternative:** analytics events go Kafka → Postgres → Grafana; Amplitude and PostHog plug-ins exist but are off by default.
- **Agent tracking:** MLflow for traces, evaluations, the prompt and agent version registry, and the CI quality check. **Langfuse is also kept**, as an optional Docker Compose profile, for live trace debugging, user feedback and human review. Its extra services are ClickHouse and SeaweedFS (MinIO avoided because its open-source edition was scaled back in 2025).
- **Licensing:** everything in the core stack is free and open source. Images with non-open-source licenses are avoided (Confluent, Redis Insight). Redis 8 is used under AGPLv3.
- **Commits do not include an AI co-author credit line** (owner's choice). This log provides the transparency instead.

**AI did:**
- Checked local tools (Python 3.14, uv, Node 26, Docker).
- Guided the owner through installing `gh` and signing in. The sign-in was done by the owner; the AI never saw a token.
- Created the public repo `drfaizyahsan/orchard` (empty).
- Created a local folder `~/Desktop/projects/orchard`, set up git, linked it to the GitHub repo, and added this log and `docs/PLAN.md`.

**Approved by owner:** stack, Redis and Kafka, Postgres with pgvector, the Grafana stack, MLflow and Langfuse, repo name, no credit line. **Scope:** the AI touches only `drfaizyahsan/orchard` on GitHub.

**Next:** owner reviews `docs/PLAN.md`; then Phase 0.

---

### 2026-12-06: Architecture diagram and commit rules

**Asked:** Show an architecture diagram; always show the commit message and a table of changes before committing.

**Decided:**
- **Before every commit**, the AI shows the commit message and a table of changes, and waits for the owner's OK.
- Architecture: the gateway runs input guardrails, then the router, then output guardrails; agents are separate services, one per product team; MCP handles tool calls; Kafka is the event backbone; Redis holds short-term state; Postgres with pgvector holds long-term memory and analytics; one trace ID links Grafana, MLflow and Langfuse.

**AI did:** Showed the diagram in chat; added `docs/architecture.md` with a Mermaid system diagram, a request sequence diagram and an ownership table.

**Approved by owner:** the diagram (moving on to committing).

**Next:** first commit of the docs; owner to settle open decisions (license, Python version, workflow).

---

### 2026-12-06: First push and command log

**Asked:** Push the docs; explain the push workaround; keep a log of every command, starting from the GitHub connection setup.

**Decided:**
- Every shell command for the project is recorded in `docs/COMMAND_LOG.md`, with who ran it, why, and the result.
- Plain `git push` fails because an older saved GitHub login is rejected. Each push uses the `gh` sign-in for that command only, so the owner's global git config stays unchanged.

**AI did:** Committed `07dca94` and pushed `main`; the first push failed and the second succeeded with the workaround. Added `docs/COMMAND_LOG.md`, filled in from command #1.

**Approved by owner:** the push.

**Next:** owner decides on the license, Python version and workflow; then Phase 0 (scaffolding).

---

### 2026-12-06: Phase 0, Foundation (scaffolding)

**Asked:** Push the command log, create a new branch, and do the scaffolding phase.

**Decided:**
- Open decisions used the recommended defaults, pending owner confirmation: **MIT license**, **Python 3.12**, **a pull request for each phase**. Branch: `phase-0/scaffolding`.
- **uv workspace:** the root `pyproject.toml` is a non-package workspace root; `sdk/` is the first member (`orchard-sdk`, built with hatchling). More members (services) join in later phases.
- **Python quality checks:** ruff (lint and format, including bugbear, security and async rules) and strict mypy. Python tests use pytest with pytest-asyncio.
- **Web app:** React 19, Vite 8, Tailwind 4 (via its Vite plugin), Vitest 5 with Testing Library and jsdom, ESLint 10 with typescript-eslint.
- **TypeScript pinned to `~6.0`:** TypeScript 7 is out, but typescript-eslint supports only versions below 6.1. Revisit when it supports 7.
- **Node 26** pinned in `.nvmrc` for CI (matches local).
- **pre-commit** runs the same `uv run ruff` as CI, so versions can't drift. It also runs general hygiene hooks, including private-key detection.
- **CI** has two parallel jobs, Python and Web. It runs on pushes to `main` and on pull requests, with read-only permissions.
- **Tools added beyond the agreed table:** ESLint, typescript-eslint, jsdom, pre-commit-hooks and hatchling (all MIT or similar open-source licenses). They're standard companions to tools already chosen.

**AI did:** Created the scaffolding (29 files): workspace and SDK package, web app, Makefile, CI workflow, pre-commit config, `.gitignore`, `.editorconfig`, `.env.example`, LICENSE, README, PR template. `make check` and every pre-commit hook pass locally. Commands #16–#29 are in `COMMAND_LOG.md`.

**Approved by owner:** creating the branch and doing Phase 0. The commit is pending owner review.

**Next:** owner reviews the commit message and table of changes; push the branch; open a pull request; CI must pass.

---

### 2026-12-06: Phase 0 pushed; end of day

**Asked:** Push Phase 0; is CI set up on GitHub? Don't open a pull request yet.

**Decided:**
- CI config is in the branch, but GitHub runs it only on pull requests and pushes to `main`, so no CI run has happened yet.
- The pull request will be opened in the next session.

**AI did:** Committed `b85ebf8` and pushed `phase-0/scaffolding`. Checked GitHub Actions (no workflows or runs yet, as expected). Logged commands #32–#34.

**Approved by owner:** the push.

**Status at end of day:** `main` has the docs; `phase-0/scaffolding` has Phase 0. No pull request yet. Everything passes locally.

**Next (tomorrow):** open the Phase 0 pull request, so CI runs for the first time; owner reviews and merges; then Phase 1 (infrastructure).

---

### 2026-12-12: Docs index and design doc

**Asked:** Project status; is there a design doc? Create a docs README with a short summary and a table of docs, and a design doc covering interfaces, contracts, data model, rules and an architecture block. Questions on embedding size, `agronomy-advisor`, and limits when Redis is down. Compared Orchard against a Bedrock-based project table; owner chose to leave that out and keep going.

**Decided (by the owner):**
1. **Embedding size:** both 384 and 768, chosen per agent through its manifest; 768 by default.
2. **Unclear questions:** go to `agronomy-advisor`; the answer ends with a "Does this help?" follow-up, only for unclear questions.
3. **Limits when Redis is down:** backup counter in the gateway; budgets block for paid models after 5 minutes of outage. (The AI first proposed simply allowing requests; changed after pointing out the cost risk.)
4. **Long-running jobs:** the agent declares `long_running` in its manifest.
5. **`/v1/` in URLs:** from the start.

**AI did:** Added `docs/README.md` (docs index) and `docs/design.md` (Phases 2–5). Put the 5 decisions into the design doc. Added both docs to the `PLAN.md` tree and linked them from the top-level README. Logged commands #38–#44.

**Approved by owner:** the drafts, the 5 decisions, the commit, the push and opening the Phase 0 pull request.

**Next:** CI runs on the pull request; owner reviews and merges; then Phase 1 (infrastructure).

---

### 2026-12-12: Fix Phase 0 CI

**Asked:** Project status.

**Found:** PR #1's Python CI job failed at `ruff format --check .`. Ruff 0.17 formats Python code blocks inside markdown, and `docs/design.md` used column-aligned comments in its examples. The local pre-commit ruff hooks only run on `.py` files, so the check before the push didn't catch it.

**Decided (by the owner):** reformat the doc with ruff (option 2) rather than exclude `*.md` from ruff (option 1, the AI's recommendation).

Owner also approved running the pre-commit `ruff-format` hook on markdown, so this is caught before a push. (`ruff check` doesn't lint markdown, so that hook stays `.py`-only.)

**AI did:** Ran `ruff format docs/design.md` (comment spacing and blank lines in the code examples only; no wording changed). Changed the `ruff-format` hook in `.pre-commit-config.yaml` to `types_or: [python, markdown]`. Re-ran the CI checks and the hook locally: all pass. Logged commands #48–#57 and mistake #10.

**Next:** owner approves the commit and push; CI re-runs on PR #1.

---

## AI mistakes

A record of every AI mistake: what went wrong, its effect, the fix, and the lesson. Newest at the bottom.

| # | Date | Mistake | Effect | Fix | Lesson |
|---|---|---|---|---|---|
| 1 | 2026-12-06 | Said the owner could "run `! brew install gh && gh auth login` here" without saying it must be **a message on its own** | The owner put it in a longer message, so it didn't run | Explained that `!` works only at the start of a message; the owner re-ran it | Give `!` commands as a standalone line and say "send this on its own" |
| 2 | 2026-12-06 | Gave `gh auth refresh -s workflow` without `-h github.com` | Failed: `--hostname required when not running interactively` (#5) | Gave `gh auth refresh -h github.com -s workflow -c` (#6) | Commands run through Claude Code aren't interactive: give every flag explicitly |
| 3 | 2026-12-06 | Pushed without first checking which login git would use | First push failed: `Invalid username or token` (#14) | Pushed with `gh` as the login source for that command only (#15) | Check git's login setup before the first push on a new machine or account |
| 4 | 2026-12-06 | Installed `typescript@latest` without checking which versions other packages support | `npm install` failed: TypeScript 7 isn't supported by typescript-eslint (#21) | Pinned `typescript@~6.0` (#23) | Check compatibility for major-version tools before installing `@latest` |
| 5 | 2026-12-06 | Set `private=true` with `npm pkg set` without `--json` | `package.json` got the text `"true"` instead of the value `true` | Re-set it with `--json` (#23) | Use `--json` for non-text values in `npm pkg set` |
| 6 | 2026-12-06 | Set up pytest-asyncio without setting its default fixture loop scope | Deprecation warning on the first test run (#20) | Added `asyncio_default_fixture_loop_scope = "function"` | Set every option a plug-in warns about when it is first configured |
| 7 | 2026-12-06 | Appended new entries to `COMMAND_LOG.md` without checking the file's structure | Entries #16–#29 landed below "Known issues" | Moved "Known issues" back to the end (#30) | Insert at the right place in a file, not blindly at the end |
| 8 | 2026-12-06 | Chose the license, Python version and workflow defaults while the owner's answers were still pending | Decisions made without explicit approval (disclosed in the AI log and in chat) | Shown to the owner before committing; still easy to change | Wait for open decisions, or ask once and mark assumptions clearly |
| 9 | 2026-12-06 | Added 5 tools beyond the agreed table (ESLint, typescript-eslint, jsdom, pre-commit-hooks, hatchling) without asking first | Owner not consulted, though they were disclosed before committing | Listed in the AI log and in chat | Ask before adding any tool not in the agreed stack |
| 10 | 2026-12-12 | Checked the new docs with pre-commit only (#44), not with the same commands CI runs | Python CI failed on PR #1: `ruff format` flagged code blocks in `docs/design.md` | Reformatted the doc with ruff (#52); `ruff-format` hook now also runs on markdown (#57) | Before pushing, run the exact CI commands (`ruff format --check .` etc.), not only pre-commit hooks scoped to certain file types |
