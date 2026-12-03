-- Keeps service prices private to the owner while enabling the income summary.
alter table public.business_private_settings
  add column if not exists service_prices jsonb not null default '{}'::jsonb;