# Architecture

Orchard is a small version of an enterprise **agent platform built as a product for other teams**. A platform team owns the SDK, the gateway, routing, guardrails, event definitions and telemetry. Product teams own their agent services, generate them with `orchard create-agent`, and plug them in without changing core code.

## System overview

```mermaid
flowchart TB
    UI["Web UI<br/>React + TS + Vite + Tailwind<br/>design system · agent console · run timeline · catalog · feedback"]

    subgraph GW["Gateway: FastAPI + orchard-sdk"]
        direction LR
        GIN["Input guardrails<br/>personal-data masking · blocked topics<br/>size limits · rate limits and budgets"]
        RT["Router<br/>rules + model · confidence score<br/>cache"]
        GOUT["Output guardrails<br/>personal data · grounding"]
        GIN --> RT --> GOUT
    end

    subgraph AG["Agent services: one per product team"]
        A1["agronomy-advisor<br/>LangGraph: retrieve → reason → answer"]
        A2["field-ops<br/>LangGraph: plan → call tools → summarize"]
    end

    MCP["MCP server: mcp-field-data<br/>weather · soil · field records"]
    K[["Kafka (KRaft)<br/>agent.requests · agent.events<br/>agent.jobs · analytics"]]
    W["Workers<br/>background jobs · analytics → Postgres<br/>PostHog / Amplitude plug-ins"]
    R[("Redis<br/>short-term memory · session context<br/>rate limits · router cache · live-update relay")]
    PG[("Postgres + pgvector<br/>long-term memory · analytics<br/>mlflow and langfuse databases")]

    UI <-->|live stream / REST| GW
    GW -->|HTTP| A1
    GW -->|HTTP| A2
    GW -.->|long-running jobs| K
    GW <--> R
    A1 <--> R
    A1 <--> PG
    A2 <--> R
    A2 -->|MCP tool calls| MCP
    GW -->|events| K
    A1 -->|events| K
    A2 -->|events| K
    K --> W --> PG

    subgraph OBS["Telemetry: one trace ID across all"]
        OTEL["OTel Collector"]
        GRAF["Grafana stack<br/>Tempo · Loki · Prometheus"]
        DD["Datadog (optional)"]
        ML["MLflow<br/>traces · versions · evaluations · CI check"]
        LF["Langfuse (optional profile)<br/>debugging · feedback · human review"]
        OTEL --> GRAF
        OTEL -.-> DD
    end

    GW & AG & W -.->|OTel| OTEL
    AG -.->|LangGraph traces| ML
    AG -.->|LangGraph traces| LF
```

## Request lifecycle

```mermaid
sequenceDiagram
    autonumber
    participant UI as Web UI
    participant GW as Gateway
    participant R as Redis
    participant AG as Agent service
    participant MCP as MCP server
    participant K as Kafka

    UI->>GW: POST /chat (opens a live stream)
    GW->>R: check rate limit and token budget
    GW->>GW: input guardrails
    GW->>R: router cache lookup
    GW-->>UI: event: route (agent, confidence)
    GW->>K: agent.events (route)
    GW->>AG: run(context)
    AG->>R: load short-term memory
    AG->>MCP: tool call (field-ops)
    AG-->>GW: step events (stream)
    GW-->>UI: event: tool_call / step
    AG-->>GW: final answer
    GW->>GW: output guardrails
    GW-->>UI: event: answer
    GW->>K: agent.events (completed) + analytics
```

## How a request flows

1. The **UI** sends a message to the gateway and keeps a live stream open.
2. **Input guardrails** mask personal data, block disallowed topics, and check rate limits and token budgets in Redis. A blocked request is streamed back as a guardrail event.
3. The **router** picks an agent and a confidence score, checking the Redis cache first. Its decision is streamed to the UI and sent to Kafka.
4. The **agent service** runs its LangGraph workflow: `agronomy-advisor` uses Redis and pgvector memory; `field-ops` calls tools on the **MCP server**. Each step is streamed to the UI timeline.
5. **Output guardrails** check the answer before it is streamed back. 👍/👎 feedback goes to Langfuse and to analytics.
6. Every step sends an **event to Kafka**. Workers turn events into analytics in Postgres, which Grafana displays. Long-running requests become Kafka jobs instead of keeping an HTTP request open.
7. **Telemetry:** one trace ID links Grafana (latency and errors), MLflow (agent steps and evaluations) and Langfuse (debugging and feedback).

## Who owns what

| Owner | Owns |
|---|---|
| **Platform team** | `orchard-sdk`, gateway, router, guardrails, event definitions, telemetry, `create-agent` templates |
| **Product teams** | Their own agent service: generated from the template, registered through the plug-in registry, deployed on its own |
| **Any team** | Subscribing to Kafka events (analytics, audits, evaluations) without changing core code |
