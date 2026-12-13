# 🌳 Orchard

[![CI](https://github.com/drfaizyahsan/orchard/actions/workflows/ci.yml/badge.svg)](https://github.com/drfaizyahsan/orchard/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
![Python 3.12+](https://img.shields.io/badge/python-3.12%2B-blue)

**A production-grade agent SDK and federated AI platform**: shared context, routing, guardrails and pluggable components, with Python agent services and a React workflow UI.

A platform team owns the SDK, gateway, router, guardrails, events and telemetry. Product teams generate their own agent services with `orchard create-agent` and plug them in without changing core code.

> 🚧 **Work in progress.** Built in phases; see [`docs/PLAN.md`](docs/PLAN.md). The demo uses an agri-science example with made-up data.

## Architecture

```mermaid
flowchart LR
    UI["React UI"] <-->|live stream| GW["Gateway<br/>guardrails · router"]
    GW --> A1["agronomy-advisor<br/>LangGraph"]
    GW --> A2["field-ops<br/>LangGraph"]
    A2 -->|MCP| MCP["MCP tool server"]
    GW & A1 & A2 --> K[["Kafka"]]
    GW & A1 & A2 <--> R[("Redis")]
    A1 <--> PG[("Postgres + pgvector")]
    K --> W["Workers"] --> PG
    GW & A1 & A2 -.-> OBS["OpenTelemetry → Grafana<br/>MLflow · Langfuse"]
```

Full diagrams and the request lifecycle: [`docs/architecture.md`](docs/architecture.md).
Interfaces, contracts and data model: [`docs/design.md`](docs/design.md). Every doc and its purpose: [`docs/README.md`](docs/README.md).

## Stack

| Area | Tools |
|---|---|
| Agent services | Python 3.12, FastAPI, Pydantic, LangGraph, MCP |
| Data and messaging | Redis, Kafka (KRaft mode), Postgres + pgvector |
| Agent tracking and evaluation | MLflow, Langfuse (optional) |
| Monitoring | OpenTelemetry, Grafana, Tempo, Loki, Prometheus (Datadog-ready) |
| Frontend | React, TypeScript, Vite, Tailwind CSS |
| Tooling | uv, ruff, mypy, pytest, Vitest, ESLint, pre-commit, Docker Compose, GitHub Actions |

Every core tool is free and open source. The project runs with **no API keys**, using a built-in stand-in model.

## Status

| Phase | | Status |
|---|---|---|
| 0 | Foundation: repo layout, tooling, CI | ✅ |
| 1 | Infrastructure: Docker Compose stack | ⏳ |
| 2 | SDK core: context, memory, models, plug-ins, events | ⏳ |
| 3 | Router and guardrails | ⏳ |
| 4 | Tools and MCP | ⏳ |
| 5 | Agent services and gateway | ⏳ |
| 6 | Telemetry: OpenTelemetry, MLflow, Langfuse | ⏳ |
| 7 | Evaluations and CI quality check | ⏳ |
| 8 | SDK templates and `create-agent` | ⏳ |
| 9 | React UI and design system | ⏳ |
| 10 | Polish and v0.1.0 | ⏳ |

## Quickstart

Requires [uv](https://docs.astral.sh/uv/), Node 24+ and Docker.

```bash
git clone https://github.com/drfaizyahsan/orchard.git
cd orchard
make install     # Python + web dependencies, git hooks
make check       # lint, type checks, tests
cd web && npm run dev   # UI at http://localhost:5173
```

Run `make` with no target to list every command.

## Repo layout

```text
sdk/        orchard-sdk: the platform SDK
web/        React workflow UI
docs/       plan, architecture, design, AI log, command log
.github/    CI workflows
```

More folders (`services/`, `templates/`, `evals/`, `infra/`) arrive with their phases; see the target layout in [`docs/PLAN.md`](docs/PLAN.md).

## How this was built

Built with Claude Code as an AI pair programmer. Every decision and command is recorded in [`docs/AI_LOG.md`](docs/AI_LOG.md) and [`docs/COMMAND_LOG.md`](docs/COMMAND_LOG.md).

## License

[MIT](LICENSE)
