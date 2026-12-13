# Orchard: Design

> **Status: draft for review.** Everything here is a proposal until the owner approves it. Values such as time limits, expiry times and thresholds are starting points that will be tuned with tests.
>
> **Scope:** Phases 2–5 (SDK core, router and guardrails, tools and MCP, agent services and gateway). Later phases add sections as they start.
>
> **Related:** [`PLAN.md`](PLAN.md) covers what gets built and when; [`architecture.md`](architecture.md) has the system diagram and request lifecycle. This doc covers **how**.

## 1. Goals and non-goals

**Goals**
- A product team can add an agent service **without changing core code**: generate it, register it, and it shows up in the catalog.
- Each part works behind a **typed interface**, so models, memory, tools, guardrails and analytics destinations can be swapped through configuration.
- One **trace ID** links every step of a request across HTTP, Kafka and MCP.
- Runs **offline by default**: stand-in model, local services, no API keys.

**Non-goals**
- Multi-region deployment, Kubernetes, or high availability. Docker Compose only.
- Real sign-in. A fixed demo user and an `X-Orchard-User` header stand in for it.
- Production-scale load. The targets in §7 are for a single laptop.

---

## 2. Architecture block

### 2.1 Layers and dependencies

Code may only depend **downward**. Agent services and the gateway depend on `orchard-sdk`, never on each other.

```mermaid
flowchart TB
    subgraph APPS["Applications (deployable services)"]
        GW["services/gateway"]
        AGS["services/agents/*"]
        MCPS["services/mcp-field-data"]
        WK["services/workers"]
    end

    subgraph SDK["orchard-sdk"]
        direction TB
        L1["agents · router · guardrails · cli"]
        L2["context · memory · tools · llm · events · telemetry · analytics"]
        L3["plugins.py (registry) · contracts (Pydantic models)"]
        L1 --> L2 --> L3
    end

    subgraph EXT["External libraries"]
        LG["LangGraph"]
        MC["MCP SDK"]
        IO["redis · aiokafka · Postgres driver"]
        OT["OpenTelemetry · MLflow · Langfuse"]
    end

    GW & AGS & WK --> L1
    MCPS --> MC
    L2 --> LG & MC & IO & OT
```

### 2.2 Components

| Component | Runs as | Responsibility | Talks to |
|---|---|---|---|
| Gateway | FastAPI service | Public API, input/output guardrails, routing, streaming to the UI, feedback | Redis, Kafka, agent services |
| Agent service | FastAPI service, one per agent | Runs one LangGraph workflow; exposes `/run` and `/manifest` | Redis, Postgres, MCP server, Kafka |
| MCP server | MCP server over HTTP | Weather, soil and field tools with made-up data | (none) |
| Workers | Python process(es) | Kafka consumers: background jobs, analytics → Postgres | Kafka, Postgres |
| Web UI | Vite dev server or static files | Agent console, run timeline, catalog, feedback | Gateway only |

### 2.3 Deployment (Docker Compose)

| Service | Port (host) | Profile |
|---|---|---|
| `gateway` | 8000 | core |
| `agronomy-advisor` | 8101 | core |
| `field-ops` | 8102 | core |
| `mcp-field-data` | 8201 | core |
| `workers` | (none) | core |
| `web` | 5173 | core |
| `postgres` (pgvector) | 5432 | core |
| `redis` | 6379 | core |
| `kafka` (KRaft) | 9092 | core |
| `kafbat-ui` | 8080 | core |
| `mlflow` | 5000 | core |
| `otel-collector` | 4317 / 4318 | core |
| `grafana` (with Tempo, Loki, Prometheus) | 3000 | core |
| `langfuse` (with ClickHouse, SeaweedFS) | 3001 | `langfuse` |

Agent services find each other through the **agent registry** (§3.5), not hard-coded URLs.

---

## 3. SDK interfaces

Sketches, not final code. Every model is a Pydantic model; every interface is a `typing.Protocol` or an abstract class.

### 3.1 Shared context

Passed into every agent run and carried across services. Serialized as JSON.

```python
class Context(BaseModel):
    run_id: UUID
    session_id: str
    user_id: str
    trace_id: str                      # W3C trace ID (32 hex characters)
    agent: str | None = None           # set by the router
    locale: str = "en"
    budget_tokens_left: int
    metadata: dict[str, str] = {}      # free-form; never personal data
```

### 3.2 Agent

```python
class Agent(ABC):
    name: ClassVar[str]                # unique, kebab-case, e.g. "field-ops"
    description: ClassVar[str]         # shown in the catalog and used by the router
    version: ClassVar[str]

    @abstractmethod
    def build_graph(self) -> CompiledStateGraph: ...

    async def run(self, ctx: Context, message: str) -> AsyncIterator[StreamEvent]:
        """Runs the graph and yields stream events (§4.2). Provided by the base class."""
```

The base class handles memory loading and saving, sending events, tracing and token counting. Subclasses only build the graph.

### 3.3 Models

```python
class ChatModel(Protocol):
    async def complete(self, messages: list[Message], *, max_tokens: int) -> Completion: ...
    async def stream(self, messages: list[Message], *, max_tokens: int) -> AsyncIterator[str]: ...

class Embedder(Protocol):
    dimensions: int
    async def embed(self, texts: list[str]) -> list[list[float]]: ...
```

Plug-ins: `fake` (default, fixed answers, so results don't change between runs), `ollama`, `anthropic`, `openai`. Chosen with `ORCHARD_LLM_PROVIDER`.

**Embedding size is chosen per agent.** Each agent declares its embedder in its manifest (§4.3). The router picks the agent, and the agent's embedder decides the size. A question is always embedded with the **same model** as the documents it searches, so one agent never mixes sizes.

| Size | Example model (Ollama) | Longest input | Model memory | Use when |
|---|---|---|---|---|
| **768 (platform default)** | `nomic-embed-text` | 8,192 tokens | ~270 MB | Long documents; better quality |
| 384 | `all-minilm` | 256 tokens | ~50 MB | Short texts; lowest memory and storage |

Storage is about 6.4 KB per chunk at 768 and 3.3 KB at 384, counting the vector and its index entry. `agronomy-advisor` uses 768. The 384 path is tested in Phase 2 with the stand-in embedder, which can produce either size. Supporting a new size needs only a new index (§5.1). Changing an agent's model means re-embedding that agent's documents only.

### 3.4 Memory

```python
class ShortTermMemory(Protocol):      # Redis
    async def load(self, session_id: str, limit: int = 20) -> list[Message]: ...
    async def append(self, session_id: str, message: Message) -> None: ...

class LongTermMemory(Protocol):       # pgvector
    async def search(self, agent: str, query: str, k: int = 5) -> list[Document]: ...
    async def add(self, agent: str, docs: list[Document]) -> None: ...
```

### 3.5 Plug-in registry

Teams register components through **Python entry points**, so installing a package is enough to plug it in.

| Entry-point group | Registers |
|---|---|
| `orchard.agents` | `Agent` subclasses |
| `orchard.llm` | `ChatModel` / `Embedder` factories |
| `orchard.guardrails` | `Guardrail` classes |
| `orchard.analytics` | Analytics destinations |

The **agent registry** in the gateway is filled at startup from `ORCHARD_AGENTS` (`name=url` pairs). It calls each service's `GET /manifest`, and checks it again every 30 s.

### 3.6 Guardrails and router

```python
class Guardrail(Protocol):
    name: str
    stage: Literal["input", "output"]
    async def check(self, ctx: Context, text: str) -> GuardrailResult: ...

class GuardrailResult(BaseModel):
    action: Literal["allow", "mask", "block"]
    text: str                          # possibly masked
    reason: str | None = None

class Router(Protocol):
    async def route(self, ctx: Context, message: str) -> RouteDecision: ...

class RouteDecision(BaseModel):
    agent: str
    confidence: float                  # 0.0–1.0
    method: Literal["rule", "model", "cache", "fallback"]
```

### 3.7 Tools

The SDK's MCP client lists tools from configured MCP servers and wraps them as LangGraph tools. Every call records the tool name, how long it took and its outcome in the trace. Arguments are recorded only after personal-data masking.

---

## 4. Contracts

**Rules for every contract**
- Defined once as Pydantic models in `orchard.contracts`; the UI gets TypeScript types generated from the OpenAPI schema.
- **Versioned.** Adding an optional field is fine within a version. Removing or renaming a field, or changing its type, needs a new version.
- **Readers ignore unknown fields**, so new fields don't break old readers.

### 4.1 Gateway HTTP API (public)

| Method and path | Request | Response | Errors |
|---|---|---|---|
| `POST /v1/chat` | `{session_id, message, agent?}` | Live stream (`text/event-stream`) of §4.2 events | 400 invalid, 429 rate limit or budget, 503 no agent available |
| `GET /v1/agents` | (none) | `[{name, description, version, status}]` | (none) |
| `GET /v1/runs/{run_id}` | (none) | `{run_id, agent, status, events[], trace_links}` | 404 |
| `POST /v1/feedback` | `{run_id, score: 1 \| -1, comment?}` | `204` | 404 unknown run |
| `GET /healthz` | (none) | `{status, checks: {redis, kafka, agents}}` | 503 if not healthy |

`agent?` in `/v1/chat` skips the router (used by the UI's "ask this agent" button).

Every response has an `X-Trace-Id` header. Errors use one shape: `{error: {code, message, trace_id}}`.

### 4.2 Stream events (`/v1/chat`)

Each event is sent with an `event:` name and a JSON `data:` body. Every body has `run_id`, `seq` (counts up from 1) and `ts`.

| Event | Extra fields | When |
|---|---|---|
| `run_started` | `trace_id` | First event, always |
| `guardrail` | `stage, name, action, reason?` | A guardrail masks or blocks |
| `route` | `agent, confidence, method` | Router has decided |
| `job_queued` | `agent` | The agent is long-running; its run was sent to the job worker (§4.3) |
| `step` | `node, status: started \| finished` | Each LangGraph node |
| `tool_call` | `tool, args_masked` | Before a tool runs |
| `tool_result` | `tool, ok, duration_ms` | After a tool runs |
| `token` | `text` | Part of the answer, while it streams |
| `answer` | `text, sources[], follow_up?` | Final answer, after output guardrails. `follow_up` is set only for unclear questions (§6.1) |
| `error` | `code, message` | Anything fails; the stream then ends |
| `done` | `status, usage: {input_tokens, output_tokens}` | Last event, always |

Order is guaranteed: `run_started` first, `done` last, `seq` with no gaps. If the connection drops, the UI calls `GET /v1/runs/{run_id}` to catch up.

### 4.3 Agent service API (internal)

| Method and path | Request | Response |
|---|---|---|
| `POST /run` | `{context: Context, message}` | Live stream of §4.2 events (`step`, `tool_*`, `token`, `answer`, `error`) |
| `GET /manifest` | (none) | `{name, description, version, examples[], tools[], embedder?, long_running}` |
| `GET /healthz` | (none) | `{status}` |

The gateway adds `run_started`, `guardrail`, `route` and `done` itself.

Manifest example:

```json
{
  "name": "agronomy-advisor",
  "description": "Answers crop questions from crop documents",
  "version": "0.1.0",
  "examples": ["When should I apply nitrogen to winter wheat?"],
  "tools": [],
  "embedder": { "provider": "ollama", "model": "nomic-embed-text", "dimensions": 768 },
  "long_running": false
}
```

- `embedder` is left out by agents that don't use long-term memory.
- **`long_running`:** the agent says whether its runs are long-running; the gateway never guesses. For `long_running: true`, the gateway doesn't call `/run` directly. It sends an `agent.job.requested` event to `agent.jobs` and streams a `job_queued` event (§4.2). The job worker runs the agent and writes its events to `run:{run_id}:stream` in Redis, and the gateway passes them on to the UI. The UI sees the same events either way; no HTTP request is held open to the agent.

### 4.4 Kafka events

**Topics**

| Topic | Key | Written by | Read by | Kept for |
|---|---|---|---|---|
| `agent.requests` | `run_id` | Gateway | Analytics worker | 7 days |
| `agent.events` | `run_id` | Gateway, agents | Analytics worker, evaluations | 7 days |
| `agent.jobs` | `run_id` | Gateway | Job worker | 1 day |
| `analytics` | `user_id` | Gateway, UI (through gateway) | Analytics worker, PostHog/Amplitude plug-ins | 30 days |

Using `run_id` as the key keeps every event of one run in order on one partition. 3 partitions per topic.

**Envelope** (every message)

```json
{
  "event_id": "uuid",
  "type": "agent.route.decided",
  "version": 1,
  "occurred_at": "2026-12-12T10:00:00Z",
  "source": "gateway",
  "trace_id": "4bf92f3577b34da6a3ce929d0e0e4736",
  "run_id": "uuid",
  "session_id": "string",
  "payload": {}
}
```

**Event types (v1):** `agent.request.received`, `agent.guardrail.triggered`, `agent.route.decided`, `agent.step.finished`, `agent.tool.called`, `agent.run.completed`, `agent.run.failed`, `agent.feedback.given`, `agent.job.requested`.

Kafka message headers also carry `traceparent`, so the trace continues without reading the body.

### 4.5 MCP tools (`mcp-field-data`)

| Tool | Input | Output |
|---|---|---|
| `get_weather` | `{field_id, days: 1–14}` | `{field_id, forecast: [{date, temp_c_min, temp_c_max, rain_mm}]}` |
| `get_soil` | `{field_id}` | `{field_id, ph, moisture_pct, nitrogen_ppm, sampled_on}` |
| `list_fields` | `{farm_id}` | `[{field_id, name, crop, area_ha}]` |
| `get_field_record` | `{field_id}` | `{field_id, crop, planted_on, treatments[]}` |

All data is made up and fixed, so test results never change.

---

## 5. Data model

### 5.1 Postgres

One database, with separate schemas. MLflow and Langfuse use their own databases on the same server.

```sql
-- memory: long-term memory for agents
CREATE TABLE memory.documents (
    id          uuid PRIMARY KEY,
    agent       text        NOT NULL,
    source      text        NOT NULL,        -- e.g. a document name
    chunk       text        NOT NULL,
    embedding   vector      NOT NULL,        -- no fixed size: each agent picks one (§3.3)
    dimensions  int         NOT NULL CHECK (dimensions IN (384, 768)),
    metadata    jsonb       NOT NULL DEFAULT '{}',
    created_at  timestamptz NOT NULL DEFAULT now(),
    CHECK (vector_dims(embedding) = dimensions)
);
-- one index per supported size; a new size needs only a new index
CREATE INDEX ON memory.documents USING hnsw ((embedding::vector(768)) vector_cosine_ops) WHERE dimensions = 768;
CREATE INDEX ON memory.documents USING hnsw ((embedding::vector(384)) vector_cosine_ops) WHERE dimensions = 384;
CREATE INDEX ON memory.documents (agent);

-- platform: runs and feedback
CREATE TABLE platform.runs (
    run_id        uuid PRIMARY KEY,
    session_id    text        NOT NULL,
    user_id       text        NOT NULL,
    agent         text,
    status        text        NOT NULL,      -- running | completed | failed | blocked
    trace_id      text        NOT NULL,
    input_tokens  int,
    output_tokens int,
    started_at    timestamptz NOT NULL,
    finished_at   timestamptz
);
CREATE TABLE platform.feedback (
    run_id      uuid REFERENCES platform.runs,
    score       smallint NOT NULL CHECK (score IN (-1, 1)),
    comment     text,
    created_at  timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (run_id)
);

-- analytics: written by the analytics worker from Kafka
CREATE TABLE analytics.events (
    event_id    uuid PRIMARY KEY,                -- makes repeated deliveries harmless
    type        text        NOT NULL,
    occurred_at timestamptz NOT NULL,
    run_id      uuid,
    agent       text,
    payload     jsonb       NOT NULL
);
CREATE INDEX ON analytics.events (type, occurred_at);
```

Searches must match the index, so `LongTermMemory` (§3.4) always filters by size and casts the same way. Agent code never writes this:

```sql
SELECT id, chunk, metadata
FROM memory.documents
WHERE agent = $1 AND dimensions = 768
ORDER BY embedding::vector(768) <=> $2::vector(768)
LIMIT $3;
```

### 5.2 Redis keys

| Key | Type | Holds | Expires after |
|---|---|---|---|
| `sess:{session_id}:msgs` | list | Last 20 messages of the conversation | 24 h after last use |
| `sess:{session_id}:ctx` | hash | Session context (last agent, locale) | 24 h after last use |
| `rl:{user_id}:{minute}` | counter | Requests this minute | 60 s |
| `budget:{user_id}:{date}` | counter | Tokens used today | 48 h |
| `route:{sha256(normalized message)}` | string (JSON) | Cached `RouteDecision` | 1 h |
| `run:{run_id}:stream` | stream | Live events, so a reconnecting UI can catch up | 1 h |

---

## 6. Router and guardrails

### 6.1 Router

1. **Cache:** look up the normalized message (lower case, spaces collapsed). A hit returns `method=cache`.
2. **Rules:** keyword and pattern rules from each agent's manifest `examples[]`. A match gives confidence 0.9.
3. **Model:** if no rule matched, the model picks an agent from the catalog descriptions and gives a confidence score.
4. **Threshold:** below **0.5**, the question counts as **unclear**. It goes to `agronomy-advisor` with `method=fallback`, which still gives its best answer.
5. **Follow-up, for unclear questions only:** when `method=fallback`, the gateway sets `follow_up` on the `answer` event to *"Does this help? If not, tell me a bit more about what you need."* The UI shows it below the answer. Questions routed with confidence ≥ 0.5 never get a follow-up.
6. Cache only decisions with confidence ≥ 0.7, so fallback decisions are never cached.

### 6.2 Guardrail chain

| Order | Guardrail | Stage | Action | If its dependency fails |
|---|---|---|---|---|
| 1 | Size limit (4,000 characters) | input | block | (no dependency) |
| 2 | Rate limit (20 per minute per user) | input | block → 429 | **Backup counter** in the gateway's memory (below) |
| 3 | Token budget (50,000 per day per user) | input | block → 429 | **Backup counter**; with a paid model, **block** once Redis has been down for over 5 minutes |
| 4 | Personal-data masking (email, phone, card numbers) | input and output | mask | **Block** (never send unmasked data on) |
| 5 | Blocked topics (list in config) | input | block | **Block** |
| 6 | Grounding check (answer cites a source) | output | allow with a warning flag | Allow |

Every `mask` or `block` produces a `guardrail` stream event and an `agent.guardrail.triggered` Kafka event.

**When Redis is down (rate limits and budgets):**
- **Why not just allow:** budgets exist to control cost. Letting requests through would mean unlimited spending with a paid model for as long as Redis is down.
- **Why not just block:** a Redis outage would stop every agent, even though the agents work.
- **Backup counter:** the gateway counts requests and tokens in its own memory, with the same limits, so users are still served and limits still apply.
- **Paid models:** if the model is paid (Anthropic, OpenAI) and Redis has been down for more than 5 minutes, budget checks **block** with `budget_exceeded`. That caps the money at risk. The stand-in model and Ollama are never blocked this way.
- **Known gap:** each gateway copy counts separately, so with N copies the real limit is N times the setting. Compose runs one copy, so it's exact here.
- **Visible:** each request checked by the backup counter logs a warning and adds to `orchard_guardrail_fallback_total`, shown in Grafana. Once Redis is back, checks go back to Redis.

---

## 7. Performance and reliability

### 7.1 Targets (laptop, stand-in model)

| Measure | Target (p95) |
|---|---|
| Router decision, cache hit | < 5 ms |
| Router decision, rules | < 20 ms |
| Time to first stream event (`run_started`) | < 100 ms |
| Time to `route` event | < 300 ms |
| Full run, stand-in model, one tool call | < 2 s |

Measured in Phase 6 from traces; checked in CI in Phase 7.

### 7.2 Time limits and retries

| Call | Time limit | Retries |
|---|---|---|
| Gateway → agent `/run` | 5 s to connect, 60 s total | 2, with backoff, **only before the first event arrives** (never repeat a run that has started) |
| Agent → MCP tool | 10 s | 1, only for tools marked as safe to repeat |
| Agent → model | 30 s | 2, with backoff |
| Redis | 200 ms | 0 (see the guardrail rules in §6.2) |
| Kafka send | 5 s | Producer retries built in; `acks=all`, idempotent producer |

Sending to Kafka **never blocks the answer**. If it fails, the error is logged and counted, and the user still gets the answer.

### 7.3 Delivery and errors

- Kafka readers get each message **at least once**. They store `event_id` with a unique constraint, so repeats do nothing.
- Each agent run either finishes with `done` or with `error` then `done`. The UI never waits forever.
- Error codes: `invalid_request`, `rate_limited`, `budget_exceeded`, `blocked`, `no_agent`, `agent_timeout`, `agent_error`, `internal`.

### 7.4 Trace ID propagation

| Hop | Carried in |
|---|---|
| UI → gateway | Gateway starts the trace; returns `X-Trace-Id` |
| Gateway → agent | `traceparent` HTTP header, plus `Context.trace_id` |
| Agent → MCP | `traceparent` in the MCP request's `_meta` |
| Any → Kafka | `traceparent` message header, plus `trace_id` in the envelope |
| → MLflow, Langfuse | `trace_id` attached as a tag on the MLflow trace and the Langfuse trace |

---

## 8. Options considered

| Decision | Chosen | Alternatives | Why |
|---|---|---|---|
| Streaming to the UI | Server-sent events (`text/event-stream`) | WebSockets | One-way updates are all we need; works over plain HTTP and is easy to test with `curl` |
| Gateway → agent calls | HTTP with streaming | Kafka request/response, gRPC | Simple and easy to debug; Kafka is kept for events and long jobs |
| Plug-in discovery | Python entry points | Config file of import paths, a plug-in service | Built into Python; installing a package registers it |
| Agent discovery | `ORCHARD_AGENTS` + `/manifest` | Service discovery tool (Consul and others) | No extra service; enough for Compose |
| Event format | Own envelope, close to CloudEvents | Avro or Protobuf with a schema registry | No extra service; Pydantic gives checks; can move to a registry later |
| Vector search | pgvector (HNSW index) | Dedicated vector database | One less service; Postgres is already there |
| Router | Rules, then model, with cache | Model only | Fast, cheap and predictable for common questions |
| Embedding size | Chosen per agent (384 or 768), 768 by default | One size for the whole platform | Each team picks the model that suits its documents; fits the platform idea; costs one index per size |
| Limits when Redis is down | Backup counter in the gateway; block budgets for paid models after 5 minutes | Always allow; always block | Keeps serving users without unlimited spending |

These become architecture decision records in `docs/adr/` in Phase 10.

---

## 9. Decisions

Open questions answered by the owner on 2026-12-12.

| # | Question | Decision | Where |
|---|---|---|---|
| 1 | Embedding size: 384 or 768? | **Both, chosen per agent** through its manifest; 768 is the default | §3.3, §4.3, §5.1 |
| 2 | Where do unclear questions go? | **`agronomy-advisor`**, and the answer ends with a "Does this help?" follow-up, **only for unclear questions** | §4.2, §6.1 |
| 3 | Rate limits and budgets when Redis is down? | **Backup counter** in the gateway; budgets **block** for paid models after 5 minutes of outage | §6.2 |
| 4 | What counts as a long-running job? | **The agent declares it** with `long_running` in its manifest | §4.3 |
| 5 | `/v1/` in URLs? | **From the start** | §4.1 |

No open questions right now.
