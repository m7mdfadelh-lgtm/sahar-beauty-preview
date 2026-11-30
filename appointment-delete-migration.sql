-- Allow only the configured Sahar Beauty owner to delete appointments.
-- Payment proof images attached to deleted appointments are removed by the admin page.
revoke delete on public.appointments from public, anon;
grant delete on public.appointments to authenticated;

drop policy if exists "owner deletes appointments" on public.appointments;
create policy "owner deletes appointments" on public.appointments
  for delete to authenticated
  using (
    exists (
      select 1 from public.business_private_settings p
      where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')
    )
  );

drop policy if exists "owner deletes private payment proofs" on storage.objects;
create policy "owner deletes private payment proofs" on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'payment-proofs'
    and exists (
      select 1 from public.business_private_settings p
      where p.id = 1 and lower(p.owner_email) = lower(auth.jwt()->>'email')
    )
  );