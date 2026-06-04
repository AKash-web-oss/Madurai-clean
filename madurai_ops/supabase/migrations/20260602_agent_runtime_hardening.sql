-- Production hardening for the shared agent runtime.
-- Apply after 20260601_agentic_platform.sql.

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------------
-- Rate limiting buckets used by the agent-runtime Edge Function.
-- ---------------------------------------------------------------------------
create table if not exists public.agent_rate_limits (
  id uuid primary key default gen_random_uuid(),
  subject text not null,
  action text not null,
  bucket_start timestamptz not null,
  request_count integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (subject, action, bucket_start)
);

create index if not exists idx_agent_rate_limits_subject_action
  on public.agent_rate_limits(subject, action, bucket_start desc);

create or replace function public.increment_agent_rate_limit(
  p_subject text,
  p_action text,
  p_bucket_start timestamptz,
  p_limit integer
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_count integer;
begin
  insert into public.agent_rate_limits (
    subject,
    action,
    bucket_start,
    request_count,
    created_at,
    updated_at
  )
  values (
    p_subject,
    p_action,
    p_bucket_start,
    1,
    now(),
    now()
  )
  on conflict (subject, action, bucket_start)
  do update set
    request_count = public.agent_rate_limits.request_count + 1,
    updated_at = now()
  returning request_count into v_count;

  return jsonb_build_object(
    'allowed', v_count <= p_limit,
    'request_count', v_count,
    'limit', p_limit
  );
end;
$$;

revoke all on function public.increment_agent_rate_limit(text, text, timestamptz, integer) from public;
grant execute on function public.increment_agent_rate_limit(text, text, timestamptz, integer) to service_role;

-- ---------------------------------------------------------------------------
-- Runtime cache for expensive non-personal agent outputs.
-- The current function writes reports as the source of truth; this table gives
-- a safe place for future response-level caching without changing schemas.
-- ---------------------------------------------------------------------------
create table if not exists public.agent_cache (
  cache_key text primary key,
  cache_scope text not null,
  payload jsonb not null,
  expires_at timestamptz not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_agent_cache_scope_expires
  on public.agent_cache(cache_scope, expires_at);

drop trigger if exists trg_agent_rate_limits_updated_at on public.agent_rate_limits;
create trigger trg_agent_rate_limits_updated_at
before update on public.agent_rate_limits
for each row execute function public.set_updated_at_agent_tables();

drop trigger if exists trg_agent_cache_updated_at on public.agent_cache;
create trigger trg_agent_cache_updated_at
before update on public.agent_cache
for each row execute function public.set_updated_at_agent_tables();

alter table public.agent_rate_limits enable row level security;
alter table public.agent_cache enable row level security;

drop policy if exists agent_rate_limits_select_admin on public.agent_rate_limits;
create policy agent_rate_limits_select_admin
on public.agent_rate_limits
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_cache_select_admin on public.agent_cache;
create policy agent_cache_select_admin
on public.agent_cache
for select
to authenticated
using (public.is_admin());

-- Helpful indexes for app-side report/task panels.
create index if not exists idx_agent_reports_type_target_created
  on public.agent_reports(report_type, target_profile_id, created_at desc);

create index if not exists idx_agent_tasks_type_status_created
  on public.agent_tasks(task_type, status, created_at desc);
