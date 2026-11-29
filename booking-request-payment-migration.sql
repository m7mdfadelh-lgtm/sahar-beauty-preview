-- Allow appointment requests before payment.
-- Run this once in the Sahar Beauty Supabase SQL editor before publishing the matching site code.
alter table public.appointments drop constraint if exists appointments_payment_method_check;
alter table public.appointments add constraint appointments_payment_method_check
  check (payment_method in ('pending','bit','bank','cash'));
alter table public.appointments drop constraint if exists deposit_methods_require_proof;

drop policy if exists "clients can submit pending requests" on public.appointments;
create policy "clients can submit pending requests" on public.appointments for insert to anon, authenticated
  with check (
    status = 'pending'
    and payment_method = 'pending'
    and deposit_ils = 100
    and proof_path is null
    and exists (select 1 from public.business_public_config c where c.id = 1)
    and exists (
      select 1 from public.services s
      where s.id = appointments.service
        and s.active = true
        and s.duration_minutes = appointments.duration_minutes
    )
  );
