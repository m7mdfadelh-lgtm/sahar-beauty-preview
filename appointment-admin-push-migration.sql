-- Add push notification storage and permissions for editing requests in the private admin dashboard.
-- Run once in the Sahar Beauty Supabase SQL Editor before deploying the matching site code.
create table if not exists public.admin_push_settings (
  id smallint primary key default 1 check (id = 1),
  vapid_public_key text not null,
  vapid_private_keys jsonb not null,
  updated_at timestamptz not null default now()
);
create table if not exists public.admin_push_subscriptions (
  endpoint text primary key,
  subscription jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.admin_push_events (
  event_key text primary key,
  created_at timestamptz not null default now()
);
alter table public.admin_push_settings enable row level security;
alter table public.admin_push_subscriptions enable row level security;
alter table public.admin_push_events enable row level security;
revoke all on public.admin_push_settings, public.admin_push_subscriptions, public.admin_push_events from public, anon, authenticated;

grant insert (id) on public.appointments to anon, authenticated;
grant update (client_name, phone, service, service_name, appointment_date, ready_time, makeup_start, duration_minutes)
  on public.appointments to authenticated;


