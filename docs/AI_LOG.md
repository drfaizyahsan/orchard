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
