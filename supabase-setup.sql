-- Daymark shared-list schema. Run once in your Supabase project's SQL Editor.
-- Ensure public remains an exposed schema for the Data API.

create table if not exists public.daymark_lists (
  id uuid primary key,
  token_hash text not null check (token_hash ~ '^[0-9a-f]{64}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.daymark_tasks (
  id uuid primary key default gen_random_uuid(),
  list_id uuid not null references public.daymark_lists(id) on delete cascade,
  text text not null check (char_length(btrim(text)) between 1 and 160),
  is_complete boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.daymark_lists enable row level security;
alter table public.daymark_tasks enable row level security;

revoke all on table public.daymark_lists from public, anon, authenticated;
revoke all on table public.daymark_tasks from public, anon, authenticated;
grant select, insert on table public.daymark_lists to anon;
grant select, insert, update, delete on table public.daymark_tasks to anon;

drop policy if exists daymark_list_select on public.daymark_lists;
create policy daymark_list_select
on public.daymark_lists
for select to anon
using (
  token_hash = coalesce(
    (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
    ''
  )
);

drop policy if exists daymark_list_insert on public.daymark_lists;
create policy daymark_list_insert
on public.daymark_lists
for insert to anon
with check (
  token_hash = coalesce(
    (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
    ''
  )
);

drop policy if exists daymark_task_select on public.daymark_tasks;
create policy daymark_task_select
on public.daymark_tasks
for select to anon
using (
  exists (
    select 1
    from public.daymark_lists as shared_list
    where shared_list.id = list_id
      and shared_list.token_hash = coalesce(
        (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
        ''
      )
  )
);

drop policy if exists daymark_task_insert on public.daymark_tasks;
create policy daymark_task_insert
on public.daymark_tasks
for insert to anon
with check (
  exists (
    select 1
    from public.daymark_lists as shared_list
    where shared_list.id = list_id
      and shared_list.token_hash = coalesce(
        (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
        ''
      )
  )
);

drop policy if exists daymark_task_update on public.daymark_tasks;
create policy daymark_task_update
on public.daymark_tasks
for update to anon
using (
  exists (
    select 1
    from public.daymark_lists as shared_list
    where shared_list.id = list_id
      and shared_list.token_hash = coalesce(
        (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
        ''
      )
  )
)
with check (
  exists (
    select 1
    from public.daymark_lists as shared_list
    where shared_list.id = list_id
      and shared_list.token_hash = coalesce(
        (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
        ''
      )
  )
);

drop policy if exists daymark_task_delete on public.daymark_tasks;
create policy daymark_task_delete
on public.daymark_tasks
for delete to anon
using (
  exists (
    select 1
    from public.daymark_lists as shared_list
    where shared_list.id = list_id
      and shared_list.token_hash = coalesce(
        (select current_setting('request.headers', true)::jsonb ->> 'x-share-token-hash'),
        ''
      )
  )
);
