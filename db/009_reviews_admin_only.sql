-- Guest reviews: admins only (John + Lexi, 2026-12-18).
--
-- Run once, from Lexi's Supabase login (Menu project): SQL editor -> paste
-- -> Run. Safe to run twice.
--
-- Since 2026-12-17 every staff member can sign in to Concierge, so they can
-- switch to the guest view. Until now any signed-in staff account could also
-- read guest reviews through the API; only the screens hid them. This moves
-- the rule to where it is enforced. Lexi asked for reviews to be hers and
-- Rio's only (2026-08), matching the admin gate concierge_feedback_months()
-- already has. Menu never reads this table (checked 2026-12-17).
--
-- (An earlier draft of this file also added a welcome tour and a 1111
-- preview. Both were dropped on 2026-12-18 before anything was run.)

drop policy if exists "staff read feedback" on public.concierge_feedback;
drop policy if exists "admin read feedback" on public.concierge_feedback;
create policy "admin read feedback" on public.concierge_feedback
  for select to authenticated
  using (exists (select 1 from public.staff s
                 where s.auth_uid = auth.uid()
                   and s.role = 'admin' and s.is_active));

-- Check: should list only "admin read feedback"
--   select policyname from pg_policies where tablename = 'concierge_feedback';
