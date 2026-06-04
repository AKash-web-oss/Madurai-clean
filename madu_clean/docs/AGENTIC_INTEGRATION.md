# Madu_Clean Agentic Integration

Active platform path:

```mermaid
flowchart LR
  App[Madu_Clean Flutter] --> AI[C:/Madu_AI FastAPI LangGraph]
  AI --> Grok[Grok API]
  AI --> PHP[PHP REST APIs]
  PHP --> DB[(XAMPP MySQL)]
```

Madu_Clean exposes Madu AI in the Citizen dashboard through `lib/shared/widgets/madu_ai_panel.dart`.

See `C:/Madu_AI/docs/AGENTIC_AI_INTEGRATION_REPORT.md` for the complete architecture review and production readiness report.
