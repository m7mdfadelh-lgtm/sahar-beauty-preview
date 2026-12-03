-- Sahar Beauty secure dashboard backend. Run in the Supabase SQL editor.
-- Replace the placeholder email below in the SQL editor before running; do not commit a real email.
-- Use only the browser publishable/anon key in admin-config.js; never put a service-role key in the website.

create table if not exists public.business_public_config (
  id smallint primary key default 1 check (id = 1),
  service_durations jsonb not null default '{"bridal":40,"engagement":40,"event":40,"photoshoot":40}'::jsonb,
  bit_phone text not null default '0538800769',
  bit_payment_link text not null default '',
  site_images jsonb not null default '{}'::jsonb,
  whatsapp_messages_public jsonb not null default '{"bankRequest":"مرحباً سهر، أرجو إرسال تفاصيل الحساب البنكي لتحويل العربون بقيمة 100 ₪ لحجز موعد المكياج. اسمي {name}، وأرغب بأن أكون جاهزة الساعة {ready} يوم {date}. شكرًا لكِ."}'::jsonb,
  deposit_ils integer not null default 100 check (deposit_ils = 100)
);

create table if not exists public.business_private_settings (
  id smallint primary key default 1 check (id = 1),
  owner_email text not null,
  bank_details text not null default '',
  working_hours jsonb not null default '{"sun":{"enabled":true,"start":"12:00","end":"19:00"},"mon":{"enabled":true,"start":"12:00","end":"19:00"},"tue":{"enabled":true,"start":"12:00","end":"19:00"},"wed":{"enabled":true,"start":"12:00","end":"19:00"},"thu":{"enabled":true,"start":"12:00","end":"19:00"},"fri":{"enabled":true,"start":"12:00","end":"19:00"},"sat":{"enabled":true,"start":"12:00","end":"19:00"}}'::jsonb,
  date_overrides jsonb not null default '[]'::jsonb,
  service_prices jsonb not null default '{}'::jsonb,
  whatsapp_messages jsonb not null default '{"bankDetails":"مرحبًا {name}، لتأكيد موعد المكياج، يُرجى تحويل عربون بقيمة 100 ₪ إلى الحساب التالي:\\n{bankDetails}\\nبعد التحويل، أرسلي صورة إثبات الدفع عبر WhatsApp. سأراجع التحويل وأؤكد حجزكِ. شكرًا لكِ، سهر | Sahar Beauty","approval":"مرحبًا {name}، تم تأكيد موعدكِ للمكياج بتاريخ {date}. يبدأ المكياج الساعة {start}، وستكونين جاهزة بحلول الساعة {ready}. أتطلع إلى لقائكِ! سهر | Sahar Beauty"}'::jsonb
);

create table if not exists public.appointments (
  id uuid primary key default gen_random_uuid(),
  client_name text not null,
  phone text not null,
  service text not null check (service in ('bridal','engagement','event','photoshoot')),
  service_name text,
  appointment_date date not null,
  ready_time time not null,
  makeup_start time not null,
  duration_minutes integer not null check (duration_minutes between 5 and 480),
  payment_method text not null default 'pending' check (payment_method in ('pending','bit','bank','cash')),
  deposit_ils integer not null default 100 check (deposit_ils = 100),
  proof_path text,
  status text not null default 'pending' check (status in ('pending','approved')),
  created_at timestamptz not null default now(),
  constraint appointments_request_proof_null check (payment_method <> 'pending' or proof_path is null)
);

alter table public.business_public_config enable row level security;
alter table public.business_private_settings enable row level security;
alter table public.appointments enable row level security;

drop policy if exists "public can read booking config" on public.business_public_config;
create policy "public can read booking config" on public.business_public_config for select to anon, authenticated using (true);
drop policy if exists "owner manages booking config" on public.business_public_config;
create policy "owner manages booking config" on public.business_public_config for all to authenticated
  using (exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')))
  with check (exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')));

drop policy if exists "owner reads private settings" on public.business_private_settings;
create policy "owner reads private settings" on public.business_private_settings for select to authenticated
  using (lower(owner_email) = lower(auth.jwt()->>'email'));
drop policy if exists "owner updates private settings" on public.business_private_settings;
create policy "owner updates private settings" on public.business_private_settings for update to authenticated
  using (lower(owner_email) = lower(auth.jwt()->>'email'))
  with check (lower(owner_email) = lower(auth.jwt()->>'email'));

drop policy if exists "clients can submit pending requests" on public.appointments;
create policy "clients can submit pending requests" on public.appointments for insert to anon, authenticated
  with check (
    exists (select 1 from public.business_public_config where id = 1)
    and status = 'pending' and deposit_ils = 100
    and payment_method = 'pending' and proof_path is null
  );
drop policy if exists "owner reads appointments" on public.appointments;
create policy "owner reads appointments" on public.appointments for select to authenticated
  using (exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')));
drop policy if exists "owner approves appointments" on public.appointments;
create policy "owner approves appointments" on public.appointments for update to authenticated
  using (exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')))
  with check (exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')));

grant select on public.business_public_config to anon, authenticated;
grant insert, update on public.business_public_config to authenticated;
grant select, update on public.business_private_settings to authenticated;
grant insert (client_name, phone, service, appointment_date, ready_time, makeup_start, duration_minutes, payment_method, deposit_ils, proof_path)
  on public.appointments to anon, authenticated;
grant select on public.appointments to authenticated;
grant update (status) on public.appointments to authenticated;

insert into public.business_public_config (id) values (1) on conflict (id) do nothing;
insert into public.business_private_settings (id, owner_email, bank_details)
values (1, 'REPLACE_WITH_OWNER_LOGIN_EMAIL', '') on conflict (id) do nothing;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('payment-proofs', 'payment-proofs', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = false, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "clients upload private payment proofs" on storage.objects;
create policy "clients upload private payment proofs" on storage.objects for insert to anon, authenticated
  with check (bucket_id = 'payment-proofs' and split_part(name, '/', 1) = 'pending');
drop policy if exists "owner reads private payment proofs" on storage.objects;
create policy "owner reads private payment proofs" on storage.objects for select to authenticated
  using (
    bucket_id = 'payment-proofs'
    and exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email'))
  );
-- Public portfolio images; only the owner can upload or remove files.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('site-images', 'site-images', true, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 5242880, allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "public reads Sahar site images" on storage.objects;
create policy "public reads Sahar site images" on storage.objects for select to anon, authenticated
  using (bucket_id = 'site-images');
drop policy if exists "owner uploads Sahar site images" on storage.objects;
create policy "owner uploads Sahar site images" on storage.objects for insert to authenticated
  with check (bucket_id = 'site-images' and exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')));
drop policy if exists "owner deletes Sahar site images" on storage.objects;
create policy "owner deletes Sahar site images" on storage.objects for delete to authenticated
  using (bucket_id = 'site-images' and exists (select 1 from public.business_private_settings p where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')));

-- Push notification and appointment editing support for new projects.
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





