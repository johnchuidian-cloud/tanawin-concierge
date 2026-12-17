-- Welcome tour + staff view (John, 2026-12-17).
--
-- Run once, from Lexi's Supabase login: SQL editor -> paste -> Run.
-- Safe to run twice. The app works before this is run (the tour shows its
-- built-in cards); after it, the cards Lexi edits are what guests see.
--
-- Three parts:
--   1. Where the tour's cards are stored (one more concierge_content row).
--   2. A public way to read ONLY the tour, for the 1111 shortcut on the code
--      box. Anyone can call it — the tour is public on purpose — so the body
--      returns two named rows and nothing else. It cannot be steered into
--      returning wifi, contacts or room data: there is no input at all.
--   3. Guest reviews become admin-only at the database. Until now any signed-
--      in staff account could read them through the API; only the screens
--      hid them. All staff can now sign in to Concierge (to switch to the
--      guest view), so the rule moves to where it is enforced. Lexi asked
--      for reviews to be hers and Rio's only (2026-08), matching the admin
--      gate concierge_feedback_months() already has. Menu never reads this
--      table (checked 2026-12-17).

-- 1. the tour's cards (the editor overwrites this on first save)
insert into public.concierge_content (key, value, last_reviewed) values
  ('tour', '{"cards": []}', null)
on conflict (key) do nothing;

-- 2. public read of the tour and the greeting above it
create or replace function public.concierge_tour()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
           jsonb_object_agg(c.key, jsonb_build_object('value', c.value)),
           '{}'::jsonb)
  from concierge_content c
  where c.key in ('tour', 'welcome');
$$;

-- Deliberately callable by guests (anon): this is the tour's only read path.
revoke all on function public.concierge_tour() from public;
grant execute on function public.concierge_tour() to anon, authenticated;

-- 3. reviews: admins only
drop policy if exists "staff read feedback" on public.concierge_feedback;
drop policy if exists "admin read feedback" on public.concierge_feedback;
create policy "admin read feedback" on public.concierge_feedback
  for select to authenticated
  using (exists (select 1 from public.staff s
                 where s.auth_uid = auth.uid()
                   and s.role = 'admin' and s.is_active));

-- Checks — each should come back as shown:
--   select has_function_privilege('anon', 'public.concierge_tour()', 'execute');   -- true (public by design)
--   select jsonb_object_keys(public.concierge_tour());                             -- tour, welcome (nothing else)
--   select policyname from pg_policies where tablename = 'concierge_feedback';     -- admin read feedback
