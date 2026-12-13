# Orchard docs

Orchard is a small but complete **agent SDK and federated AI platform**. A platform team owns the SDK, gateway, router, guardrails, events and telemetry. Product teams build their own agent services from a template and plug them in without changing core code. The demo uses an agri-science example with made-up data.

Start with the **plan** to see what gets built and when. Read the **architecture** next for the big picture, then the **design** for the details.

| Doc | Purpose | Read it when |
|---|---|---|
| [`PLAN.md`](PLAN.md) | Build plan: target repo layout, phases 0–10, job requirements mapped to phases, how we work, decisions | You want to know what's being built, in what order, and why |
| [`architecture.md`](architecture.md) | High-level picture: system diagram, request lifecycle, who owns what | You need the big picture in five minutes |
| [`design.md`](design.md) | Detailed design: SDK interfaces, API and event contracts, data model, router and guardrail rules, performance targets, trade-offs | You're building or reviewing a phase |
| [`AI_LOG.md`](AI_LOG.md) | Record of every AI session: what was decided, what the AI did, what the owner approved, and a table of AI mistakes | You want to know why something was done, or audit the AI's work |
| [`COMMAND_LOG.md`](COMMAND_LOG.md) | Every shell command run for the project, numbered, with who ran it, its purpose and its result | You need to reproduce a step or trace a change |
| `adr/` *(Phase 10)* | Architecture decision records: one file per major decision | You want the reasoning behind one decision |
