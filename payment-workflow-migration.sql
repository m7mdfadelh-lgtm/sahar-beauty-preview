-- Enable the manual payment-request flow after an appointment request.
-- Existing pending/approved rows are preserved. Run once in Supabase SQL Editor.
alter table public.appointments drop constraint if exists appointments_status_check;
alter table public.appointments add constraint appointments_status_check
  check (status in ('pending','awaiting_payment','payment_submitted','approved'));

-- Existing request form creates rows as pending with payment_method='pending'.
-- Payment method changes to Bit/bank only after proof upload is submitted.
create or replace function public.verify_payment_request(
  p_appointment_id uuid,
  p_client_name text,
  p_phone text
) returns boolean
language sql
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.appointments a
    where a.id = p_appointment_id
      and a.status = 'awaiting_payment'
      and lower(regexp_replace(trim(a.client_name), '\s+', ' ', 'g')) = lower(regexp_replace(trim(coalesce(p_client_name, '')), '\s+', ' ', 'g'))
      and length(regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g')) >= 9
      and right(regexp_replace(a.phone, '[^0-9]', '', 'g'), 9) = right(regexp_replace(coalesce(p_phone, ''), '[^0-9]', '', 'g'), 9)
  );
$$;

create or replace function public.submit_payment_proof(
  p_appointment_id uuid,
  p_client_name text,
  p_phone text,
  p_payment_method text,
  p_proof_path text
) returns boolean
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_payment_method not in ('bit', 'bank') then
    raise exception 'Unsupported payment method';
  end if;
  if p_proof_path is null or split_part(p_proof_path, '/', 1) <> 'pending'
     or split_part(p_proof_path, '/', 2) <> p_appointment_id::text then
    raise exception 'Invalid proof path';
  end if;
  if not public.verify_payment_request(p_appointment_id, p_client_name, p_phone) then
    raise exception 'Booking details do not match or this payment request is no longer active';
  end if;
  if not exists (
    select 1 from storage.objects o
    where o.bucket_id = 'payment-proofs' and o.name = p_proof_path
  ) then
    raise exception 'Payment screenshot was not uploaded';
  end if;
  update public.appointments
  set payment_method = p_payment_method,
      proof_path = p_proof_path,
      status = 'payment_submitted'
  where id = p_appointment_id and status = 'awaiting_payment';
  if not found then
    raise exception 'This payment request has already been submitted';
  end if;
  return true;
end;
$$;

revoke all on function public.verify_payment_request(uuid, text, text) from public;
revoke all on function public.submit_payment_proof(uuid, text, text, text, text) from public;
grant execute on function public.verify_payment_request(uuid, text, text) to anon, authenticated;
grant execute on function public.submit_payment_proof(uuid, text, text, text, text) to anon, authenticated;
