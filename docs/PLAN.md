# Orchard: Build Plan

> A small but complete version of an enterprise **agent SDK and federated AI platform**: shared context, routing, guardrails and pluggable components, with Python agent services and a React workflow UI.

The demo uses an agri-science example (field advice, crop documents, field data tools). **All data is made up for the demo.** No client names or real data are used.

## 1. Repo layout (target)

```text
orchard/
├── sdk/                      # orchard-sdk: the platform SDK (pip-installable)
│   └── src/orchard/
│       ├── agents/           # base Agent class, LangGraph building blocks
│       ├── router/           # rule-based and model-based routing, cache in Redis
│       ├── guardrails/       # input/output checks, personal-data masking, rate limits and budgets
│       ├── memory/           # short-term (Redis) and long-term (pgvector) memory
│       ├── context/          # shared context object passed between agents
│       ├── tools/            # MCP client, tool registry
│       ├── llm/              # model plug-ins: stand-in model, Ollama, Anthropic, OpenAI
│       ├── events/           # Kafka event definitions and producer
│       ├── telemetry/        # trace destinations: OpenTelemetry, MLflow, Langfuse
│       ├── analytics/        # analytics plug-ins: Kafka, PostHog, Amplitude
│       ├── plugins.py        # plug-in registry: how teams add their own components
│       └── cli/              # `orchard create-agent`, `orchard eval`
├── templates/agent/          # template that `create-agent` copies
├── services/
│   ├── gateway/              # FastAPI: routing, streaming to the UI, feedback, agent catalog
│   ├── agents/               # example agents, each one a deployable service
│   │   ├── agronomy-advisor/ # answers questions from crop documents (pgvector)
│   │   └── field-ops/        # calls tools through MCP
│   ├── mcp-field-data/       # MCP server: weather, soil and field tools (made-up data)
│   └── workers/              # Kafka consumers: background jobs, analytics → Postgres
├── web/                      # React + TypeScript + Vite
│   ├── src/design-system/    # design tokens and reusable components
│   └── src/workflows/        # agent console, run timeline, catalog, feedback
├── evals/                    # MLflow evaluation datasets and scorers for each agent
├── infra/
│   ├── docker-compose.yml    # core stack + `langfuse` profile
│   ├── postgres/             # database setup scripts (pgvector, analytics schema)
│   ├── otel/                 # OpenTelemetry Collector config (Datadog example included)
│   └── grafana/              # pre-loaded dashboards
├── docs/
│   ├── README.md             # index: every doc and its purpose
│   ├── AI_LOG.md
│   ├── PLAN.md
│   ├── architecture.md       # Mermaid diagrams
│   ├── design.md             # interfaces, contracts, data model, rules
│   └── adr/                  # architecture decision records
├── .github/workflows/        # CI: lint, types, tests, evals, Docker image builds
├── Makefile                  # `make up`, `make test`, `make eval`, `make demo`
└── README.md                 # pitch, table linking JD bullets to code, quickstart, demo GIF
```

## 2. Phases

Each phase ends in something that works and can be shown. Each phase is developed on its own branch and becomes one pull request that the owner reviews and merges.

| # | Phase | What gets built | Done when |
|---|---|---|---|
| **0** | **Foundation** | Repo layout, uv workspace, npm setup for the web app, Makefile, ruff, mypy, pytest, pre-commit hooks, LICENSE, `.env.example`, README outline, first CI workflow | `make lint test` passes locally and in CI |
| **1** | **Infrastructure** | Docker Compose with Postgres+pgvector, Redis, Kafka (KRaft mode), Kafbat UI, MLflow, OpenTelemetry Collector and the Grafana stack; health checks; database setup scripts; `langfuse` profile (Langfuse, ClickHouse, SeaweedFS) | `make up` brings every service up healthy; `make up-full` adds Langfuse |
| **2** | **SDK core** | Shared context, model plug-ins (stand-in model first), plug-in registry, base Agent class on LangGraph, short-term memory in Redis, long-term memory in pgvector, events sent to Kafka | Unit tests pass; an example agent runs inside a test with memory and events |
| **3** | **Router and guardrails** | Rule-based and model-based router with a confidence score and Redis cache; guardrail chain (personal-data masking, blocked topics, size limits, rate limits and token budgets in Redis); every decision sent as an event | Tests cover correct routing, a blocked input and an exceeded budget |
| **4** | **Tools and MCP** | `mcp-field-data` server with made-up weather, soil and field data; MCP client and tool registry in the SDK; tool calls recorded in traces | An agent calls an MCP tool from start to finish in a test |
| **5** | **Agent services and gateway** | FastAPI gateway (`/chat` streaming live updates, `/agents` catalog, `/feedback`, `/runs/{id}`); `agronomy-advisor` and `field-ops` agent services; Kafka background jobs; analytics worker writing to Postgres | `curl` against the gateway streams the router's decision, then the tool calls, then the answer |
| **6** | **Telemetry and tracking** | OpenTelemetry instrumentation across services; MLflow tracing (`autolog`); Langfuse destination; the same trace ID in all three; Grafana dashboards for system health and product usage | One request can be followed in Grafana, MLflow and Langfuse |
| **7** | **Evaluations** | Evaluation datasets for each agent; fixed checks (routing accuracy, guardrail catch rate) and AI-graded checks; `orchard eval`; a **CI job that fails pull requests when quality drops** | CI runs evaluations and fails on a deliberately broken router |
| **8** | **SDK templates and CLI** | `orchard create-agent <name>` creates a working agent service with its tests and evaluation set, and registers it with the gateway | A newly created agent appears in the UI without any changes to the core code |
| **9** | **React UI** | Design system (tokens, Button, Card, Badge, Timeline, ChatInput); workflows: agent console with live streaming, run timeline (router → guardrails → tools → answer), agent catalog, 👍/👎 feedback, links to traces | Component tests pass; full demo works in the browser |
| **10** | **Polish and release** | README with the JD-to-code table, Mermaid architecture diagram, 5–6 architecture decision records, demo GIF, Docker images built in CI, `v0.1.0` tag | A reviewer understands the project without running it |

**Order and dependencies:** 0 → 1 → 2 → 3 → 4 → 5, then 6, 7 and 8 can be done in any order, then 9 → 10. Phase 9 can start in parallel with Phase 5 using mocked streams.

## 3. Mapping job requirements to phases

| JD item | Where it's shown |
|---|---|
| React components for platform workflows | Phase 9: `web/src/workflows`, `web/src/design-system` |
| Integrate UI with agent services and router outputs | Phases 5 and 9: live updates streamed from the gateway, run timeline |
| Python agent services, memory and context | Phases 2 and 5: `sdk/memory`, `sdk/context`, `services/agents` |
| SDK templates, internal platform components | Phases 2 and 8: `sdk/`, `templates/`, `orchard create-agent` |
| Strong Python backend | Throughout: async FastAPI, typed, tested |
| Full-stack API integration | Phases 5 and 9 |
| LangGraph / LangChain | Phases 2 and 5: graphs for each agent |
| Distributed systems and platform engineering | Phases 1, 5 and 6: Kafka, Redis, independently deployable services, OpenTelemetry |
| Federated, platform-as-a-product model | Phases 2 and 8: plug-in registry, each team owns an agent service, shared events on Kafka |
| *Nice to have:* internal SDKs and developer tools | Phase 8 |
| *Nice to have:* MCP and tool calling | Phase 4 |
| *Nice to have:* Datadog and Amplitude | Phase 6: OpenTelemetry → Datadog configuration example; Amplitude analytics plug-in |
| *Nice to have:* enterprise design systems | Phase 9: design tokens and component library |

## 4. Working agreement

- **Branches and pull requests:** one branch and one pull request per phase. The AI opens it; **the owner reviews and merges**.
- **Commits:** small, clear messages, with no AI credit line.
- **AI log:** `docs/AI_LOG.md` gets an entry for every session or phase.
- **GitHub scope:** the AI touches only `drfaizyahsan/orchard`.
- **Secrets:** none committed. `.env.example` only; real keys stay in a local `.env`, which git ignores.
- **Defaults run offline:** the stand-in model and local services. CI never calls a paid API.

## 5. Decisions

Set to the recommended defaults in Phase 0; the owner can change them.

1. **License:** MIT.
2. **Python version:** 3.12.
3. **Workflow:** one pull request for each phase, from a `phase-N/<name>` branch.
