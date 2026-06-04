-- Agentic Smart City Waste Management Platform
-- Shared backend migration for:
-- - Madu_Clean (civilian + vendor)
-- - Madurai_Ops (worker + admin)

create extension if not exists pgcrypto;
create extension if not exists pg_net;
create extension if not exists pg_cron;

-- ---------------------------------------------------------------------------
-- Existing complaint records: AI enrichment columns
-- ---------------------------------------------------------------------------
alter table public.complaints
  add column if not exists ai_waste_type text,
  add column if not exists ai_severity text,
  add column if not exists ai_urgency text,
  add column if not exists ai_duplicate_probability numeric(5,4),
  add column if not exists ai_confidence numeric(5,4),
  add column if not exists ai_recommended_action text,
  add column if not exists ai_assigned_reason text,
  add column if not exists ai_estimated_response_minutes integer,
  add column if not exists ai_route_rank integer,
  add column if not exists ai_last_processed_at timestamptz,
  add column if not exists ai_metadata jsonb not null default '{}'::jsonb;

create index if not exists idx_complaints_ai_last_processed_at
  on public.complaints(ai_last_processed_at desc);
create index if not exists idx_complaints_ai_priority
  on public.complaints(ai_urgency, ai_severity);

-- ---------------------------------------------------------------------------
-- Agent Event Queue
-- ---------------------------------------------------------------------------
create table if not exists public.agent_events (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  source_app text not null,
  source_ref text,
  complaint_id uuid null references public.complaints(id) on delete set null,
  actor_profile_id uuid null references public.profiles(id) on delete set null,
  payload jsonb not null default '{}'::jsonb,
  status text not null default 'queued'
    check (status in ('queued', 'processing', 'completed', 'failed')),
  retry_count integer not null default 0,
  next_retry_at timestamptz null,
  error_message text null,
  created_at timestamptz not null default now(),
  processed_at timestamptz null
);

create index if not exists idx_agent_events_status_created
  on public.agent_events(status, created_at asc);
create index if not exists idx_agent_events_complaint
  on public.agent_events(complaint_id);
create index if not exists idx_agent_events_type_created
  on public.agent_events(event_type, created_at desc);

-- ---------------------------------------------------------------------------
-- Agent run records (one row per agent execution)
-- ---------------------------------------------------------------------------
create table if not exists public.agent_runs (
  id uuid primary key default gen_random_uuid(),
  event_id uuid not null references public.agent_events(id) on delete cascade,
  agent_name text not null,
  provider text not null,
  model text not null,
  status text not null check (status in ('success', 'failed', 'skipped')),
  confidence numeric(5,4),
  input_payload jsonb not null default '{}'::jsonb,
  output_payload jsonb not null default '{}'::jsonb,
  error_message text null,
  started_at timestamptz not null default now(),
  finished_at timestamptz null
);

create index if not exists idx_agent_runs_event
  on public.agent_runs(event_id);
create index if not exists idx_agent_runs_agent_started
  on public.agent_runs(agent_name, started_at desc);

-- ---------------------------------------------------------------------------
-- Agent memory (long-lived structured memory by scope)
-- ---------------------------------------------------------------------------
create table if not exists public.agent_memory (
  id uuid primary key default gen_random_uuid(),
  memory_scope text not null,
  scope_key text not null,
  memory_key text not null,
  memory_value jsonb not null,
  importance numeric(5,4) not null default 0.5000,
  expires_at timestamptz null,
  updated_by_agent text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (memory_scope, scope_key, memory_key)
);

create index if not exists idx_agent_memory_scope
  on public.agent_memory(memory_scope, scope_key);
create index if not exists idx_agent_memory_expires_at
  on public.agent_memory(expires_at);

-- ---------------------------------------------------------------------------
-- Agent logs (debug + audit)
-- ---------------------------------------------------------------------------
create table if not exists public.agent_logs (
  id uuid primary key default gen_random_uuid(),
  event_id uuid null references public.agent_events(id) on delete set null,
  run_id uuid null references public.agent_runs(id) on delete set null,
  level text not null check (level in ('info', 'warn', 'error')),
  message text not null,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists idx_agent_logs_event_created
  on public.agent_logs(event_id, created_at desc);
create index if not exists idx_agent_logs_level_created
  on public.agent_logs(level, created_at desc);

-- ---------------------------------------------------------------------------
-- Agent reports (structured outputs consumed by apps)
-- ---------------------------------------------------------------------------
create table if not exists public.agent_reports (
  id uuid primary key default gen_random_uuid(),
  complaint_id uuid null references public.complaints(id) on delete cascade,
  target_profile_id uuid null references public.profiles(id) on delete set null,
  report_type text not null,
  source_agent text not null,
  confidence numeric(5,4),
  payload jsonb not null,
  created_at timestamptz not null default now()
);

create index if not exists idx_agent_reports_complaint_created
  on public.agent_reports(complaint_id, created_at desc);
create index if not exists idx_agent_reports_target_created
  on public.agent_reports(target_profile_id, created_at desc);
create index if not exists idx_agent_reports_type_created
  on public.agent_reports(report_type, created_at desc);

-- ---------------------------------------------------------------------------
-- Generated tasks from smart bin, route, copilot agents
-- ---------------------------------------------------------------------------
create table if not exists public.agent_tasks (
  id uuid primary key default gen_random_uuid(),
  task_type text not null,
  source_agent text not null,
  complaint_id uuid null references public.complaints(id) on delete set null,
  assigned_worker_id uuid null references public.profiles(id) on delete set null,
  assigned_vendor_id uuid null references public.profiles(id) on delete set null,
  ward text,
  priority text not null default 'medium',
  title text not null,
  detail text not null,
  due_at timestamptz null,
  status text not null default 'open'
    check (status in ('open', 'in_progress', 'done', 'cancelled')),
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_agent_tasks_status_priority
  on public.agent_tasks(status, priority, created_at desc);
create index if not exists idx_agent_tasks_worker
  on public.agent_tasks(assigned_worker_id, status, created_at desc);
create index if not exists idx_agent_tasks_vendor
  on public.agent_tasks(assigned_vendor_id, status, created_at desc);

-- ---------------------------------------------------------------------------
-- Trigger helpers
-- ---------------------------------------------------------------------------
create or replace function public.set_updated_at_agent_tables()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists trg_agent_memory_updated_at on public.agent_memory;
create trigger trg_agent_memory_updated_at
before update on public.agent_memory
for each row execute function public.set_updated_at_agent_tables();

drop trigger if exists trg_agent_tasks_updated_at on public.agent_tasks;
create trigger trg_agent_tasks_updated_at
before update on public.agent_tasks
for each row execute function public.set_updated_at_agent_tables();

-- ---------------------------------------------------------------------------
-- Role helper functions
-- ---------------------------------------------------------------------------
create or replace function public.is_civilian()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_user_role() = 'civilian';
$$;

create or replace function public.is_vendor()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.current_user_role() = 'vendor';
$$;

grant execute on function public.is_civilian() to authenticated;
grant execute on function public.is_vendor() to authenticated;

-- ---------------------------------------------------------------------------
-- Event enqueue helpers
-- ---------------------------------------------------------------------------
create or replace function public.enqueue_agent_event(
  p_event_type text,
  p_source_app text,
  p_source_ref text default null,
  p_complaint_id uuid default null,
  p_actor_profile_id uuid default null,
  p_payload jsonb default '{}'::jsonb
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_event_id uuid;
begin
  insert into public.agent_events (
    event_type,
    source_app,
    source_ref,
    complaint_id,
    actor_profile_id,
    payload,
    status
  )
  values (
    p_event_type,
    p_source_app,
    p_source_ref,
    p_complaint_id,
    p_actor_profile_id,
    coalesce(p_payload, '{}'::jsonb),
    'queued'
  )
  returning id into v_event_id;

  return v_event_id;
end;
$$;

revoke all on function public.enqueue_agent_event(text, text, text, uuid, uuid, jsonb) from public;
grant execute on function public.enqueue_agent_event(text, text, text, uuid, uuid, jsonb) to authenticated;
grant execute on function public.enqueue_agent_event(text, text, text, uuid, uuid, jsonb) to service_role;

create or replace function public.enqueue_complaint_created_event()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.enqueue_agent_event(
    p_event_type := 'complaint_created',
    p_source_app := 'madu_clean',
    p_source_ref := 'complaints.trigger',
    p_complaint_id := new.id,
    p_actor_profile_id := new.civilian_id,
    p_payload := jsonb_build_object(
      'complaint_id', new.id,
      'civilian_id', new.civilian_id,
      'category', new.category,
      'title', new.title,
      'description', new.description,
      'address', new.address,
      'ward', new.ward,
      'latitude', new.latitude,
      'longitude', new.longitude,
      'photo_url', new.photo_url,
      'priority', new.priority
    )
  );
  return new;
end;
$$;

drop trigger if exists trg_enqueue_complaint_created_event on public.complaints;
create trigger trg_enqueue_complaint_created_event
after insert on public.complaints
for each row execute function public.enqueue_complaint_created_event();

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.agent_events enable row level security;
alter table public.agent_runs enable row level security;
alter table public.agent_memory enable row level security;
alter table public.agent_logs enable row level security;
alter table public.agent_reports enable row level security;
alter table public.agent_tasks enable row level security;

drop policy if exists agent_events_select_admin on public.agent_events;
create policy agent_events_select_admin
on public.agent_events
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_events_select_worker on public.agent_events;
create policy agent_events_select_worker
on public.agent_events
for select
to authenticated
using (
  public.is_worker()
  and (
    actor_profile_id = (select auth.uid())
    or exists (
      select 1
      from public.complaints c
      where c.id = agent_events.complaint_id
        and c.assigned_worker_id = (select auth.uid())
    )
  )
);

drop policy if exists agent_events_select_civilian on public.agent_events;
create policy agent_events_select_civilian
on public.agent_events
for select
to authenticated
using (
  public.is_civilian()
  and exists (
    select 1
    from public.complaints c
    where c.id = agent_events.complaint_id
      and c.civilian_id = (select auth.uid())
  )
);

drop policy if exists agent_events_select_vendor on public.agent_events;
create policy agent_events_select_vendor
on public.agent_events
for select
to authenticated
using (
  public.is_vendor()
  and exists (
    select 1
    from public.complaints c
    where c.id = agent_events.complaint_id
      and c.assigned_vendor_id = (select auth.uid())
  )
);

drop policy if exists agent_runs_select_admin on public.agent_runs;
create policy agent_runs_select_admin
on public.agent_runs
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_logs_select_admin on public.agent_logs;
create policy agent_logs_select_admin
on public.agent_logs
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_memory_select_admin on public.agent_memory;
create policy agent_memory_select_admin
on public.agent_memory
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_reports_select_admin on public.agent_reports;
create policy agent_reports_select_admin
on public.agent_reports
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_reports_select_target on public.agent_reports;
create policy agent_reports_select_target
on public.agent_reports
for select
to authenticated
using (
  target_profile_id = (select auth.uid())
  or exists (
    select 1
    from public.complaints c
    where c.id = agent_reports.complaint_id
      and (
        c.civilian_id = (select auth.uid())
        or c.assigned_worker_id = (select auth.uid())
        or c.assigned_vendor_id = (select auth.uid())
      )
  )
);

drop policy if exists agent_tasks_select_admin on public.agent_tasks;
create policy agent_tasks_select_admin
on public.agent_tasks
for select
to authenticated
using (public.is_admin());

drop policy if exists agent_tasks_select_assignee on public.agent_tasks;
create policy agent_tasks_select_assignee
on public.agent_tasks
for select
to authenticated
using (
  assigned_worker_id = (select auth.uid())
  or assigned_vendor_id = (select auth.uid())
);

drop policy if exists agent_tasks_update_assigned_worker on public.agent_tasks;
create policy agent_tasks_update_assigned_worker
on public.agent_tasks
for update
to authenticated
using (assigned_worker_id = (select auth.uid()))
with check (assigned_worker_id = (select auth.uid()));

drop policy if exists agent_tasks_update_admin on public.agent_tasks;
create policy agent_tasks_update_admin
on public.agent_tasks
for update
to authenticated
using (public.is_admin())
with check (public.is_admin());

-- ---------------------------------------------------------------------------
-- Suggested cron schedule SQL (run manually once secrets are stored in Vault)
--
-- select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
-- select vault.create_secret('<sb_publishable_key>', 'publishable_key');
--
-- select cron.schedule(
--   'agent-runtime-minute',
--   '* * * * *',
--   $$
--   select net.http_post(
--     url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url')
--            || '/functions/v1/agent-runtime',
--     headers := jsonb_build_object(
--       'Content-Type', 'application/json',
--       'Authorization', 'Bearer ' || (select decrypted_secret from vault.decrypted_secrets where name = 'publishable_key')
--     ),
--     body := '{"mode":"process_queue","limit":10}'::jsonb
--   );
--   $$
-- );
-- ---------------------------------------------------------------------------
