# Agentic Platform

Active platform path:

```mermaid
flowchart LR
  App[Madurai_Ops Flutter] --> AI[C:/Madu_AI FastAPI LangGraph]
  AI --> Grok[Grok API]
  AI --> PHP[PHP REST APIs]
  PHP --> DB[(XAMPP MySQL)]
```

See `C:/Madu_AI/docs/AGENTIC_AI_INTEGRATION_REPORT.md` for architecture, missing components, integration plan, scalability, and production readiness.

Supabase, OpenAI, and Gemini are not used by the active app path.
