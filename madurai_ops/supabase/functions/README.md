# Supabase Edge Functions

## `admin-create-worker`

Used by `madurai_ops` admin-only Worker Management screen.

### Deploy

```bash
supabase functions deploy admin-create-worker --project-ref nhlkluccssdhmxmyobup
```

### Required secrets

Set these in Supabase project secrets before invoking:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`

Example:

```bash
supabase secrets set \
  SUPABASE_URL=https://nhlkluccssdhmxmyobup.supabase.co \
  SUPABASE_ANON_KEY=sb_publishable_xxx \
  SUPABASE_SERVICE_ROLE_KEY=sb_secret_xxx \
  --project-ref nhlkluccssdhmxmyobup
```

## `agent-runtime`

Unified agent coordinator for:
- Complaint Analysis Agent
- Auto Assignment Agent
- Route Optimization Agent
- Vendor Matching Agent
- Smart Bin Agent
- Cleanliness Score Agent
- City Insights Agent
- Worker Assistant
- Admin Copilot
- Citizen Assistant

### Deploy

```bash
supabase functions deploy agent-runtime --project-ref nhlkluccssdhmxmyobup
```

JWT verification for this function is disabled via `supabase/config.toml` and
the function enforces caller authorization internally (user token for app
actions or `x-agent-cron-secret` for cron-style queue processing).

### Required secrets

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `SUPABASE_SERVICE_ROLE_KEY`
- `OPENAI_API_KEY`
- `OPENAI_MODEL` (optional, default: `gpt-5.2`)
- `OPENAI_BASE_URL` (optional, default: `https://api.openai.com/v1/responses`)
- `GEMINI_API_KEY`
- `GEMINI_MODEL` (optional, default: `gemini-3.5-flash`)
- `GEMINI_BASE_URL` (optional, default: `https://generativelanguage.googleapis.com/v1beta/models`)
- `AGENT_CRON_SECRET` (required only for cron/webhook style queue processing)
- `AGENT_ALLOWED_ORIGIN` (optional, default `*`; set to your app/web origins in production)
- `AGENT_REQUEST_TIMEOUT_MS` (optional, default `25000`)
- `AGENT_REQUEST_RETRIES` (optional, default `2`)
- `AGENT_MAX_EVENT_RETRIES` (optional, default `3`)

Example:

```bash
supabase secrets set \
  OPENAI_API_KEY=sk-... \
  OPENAI_MODEL=gpt-5.2 \
  GEMINI_API_KEY=AIza... \
  GEMINI_MODEL=gemini-3.5-flash \
  AGENT_CRON_SECRET=replace_with_long_random_secret \
  --project-ref nhlkluccssdhmxmyobup
```

### Required migrations

Apply migrations in order before deployment:

- `supabase/migrations/20260531_base_platform.sql`
- `supabase/migrations/20260601_agentic_platform.sql`
- `supabase/migrations/20260601_guest_and_device_auth.sql`
- `supabase/migrations/20260602_agent_runtime_hardening.sql`

The hardening migration adds rate-limit buckets, cache storage, and indexes used by app-side report/task panels.

### Monitoring

Admins or cron callers can invoke:

```json
{"mode":"monitoring"}
```

The response includes provider configuration status, queue counts, failed events, open agent task count, recent runs, and recent errors.
