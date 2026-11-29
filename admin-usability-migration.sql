-- Adds private admin-only hours and date exceptions.
-- Run once in Supabase SQL Editor for existing Sahar Beauty projects.
alter table public.business_private_settings
  add column if not exists working_hours jsonb not null default '{"sun":{"enabled":true,"start":"12:00","end":"19:00"},"mon":{"enabled":true,"start":"12:00","end":"19:00"},"tue":{"enabled":true,"start":"12:00","end":"19:00"},"wed":{"enabled":true,"start":"12:00","end":"19:00"},"thu":{"enabled":true,"start":"12:00","end":"19:00"},"fri":{"enabled":true,"start":"12:00","end":"19:00"},"sat":{"enabled":true,"start":"12:00","end":"19:00"}}'::jsonb,
  add column if not exists date_overrides jsonb not null default '[]'::jsonb;
