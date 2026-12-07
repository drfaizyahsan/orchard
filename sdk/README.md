# orchard-sdk

The Orchard platform SDK: the shared building blocks product teams use to build agents on the platform.

| Module | Purpose | Phase |
|---|---|---|
| `orchard.context` | Shared context object passed between agents | 2 |
| `orchard.llm` | Model plug-ins: stand-in model, Ollama, Anthropic, OpenAI | 2 |
| `orchard.memory` | Short-term (Redis) and long-term (pgvector) memory | 2 |
| `orchard.agents` | Base Agent class and LangGraph building blocks | 2 |
| `orchard.events` | Kafka event definitions and producer | 2 |
| `orchard.router` | Rule-based and model-based routing | 3 |
| `orchard.guardrails` | Input/output checks, rate limits, budgets | 3 |
| `orchard.tools` | MCP client and tool registry | 4 |
| `orchard.telemetry` | Trace destinations: OpenTelemetry, MLflow, Langfuse | 6 |
| `orchard.cli` | `orchard create-agent`, `orchard eval` | 7–8 |
