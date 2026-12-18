-- Remove what the first draft of db/009 left behind (2026-12-18).
--
-- Lexi ran the 2026-12-17 draft of 009 (welcome tour) before the tour was
-- dropped. Confirmed from outside on 2026-12-18: concierge_tour() answered
-- (HTTP 200, keys tour + welcome, 0 saved tour cards). The app no longer
-- calls it. This removes it and the empty 'tour' content row, and restates
-- the reviews lock from 009 (same SQL, safe to run twice) so it is certain
-- to be in place whichever draft ran.
--
-- Run once, from Lexi's Supabase login (Menu project). Safe to run twice.

drop function if exists public.concierge_tour();

delete from public.concierge_content where key = 'tour';

drop policy if exists "staff read feedback" on public.concierge_feedback;
drop policy if exists "admin read feedback" on public.concierge_feedback;
create policy "admin read feedback" on public.concierge_feedback
  for select to authenticated
  using (exists (select 1 from public.staff s
                 where s.auth_uid = auth.uid()
                   and s.role = 'admin' and s.is_active));
