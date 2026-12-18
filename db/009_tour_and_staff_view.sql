-- Welcome tour, 1111 guest preview, staff view (John + Lexi, 2026-12-17/18).
--
-- Run once, from Lexi's Supabase login (Menu project): SQL editor -> paste
-- -> Run. Safe to run twice, and safe if the first draft of this file
-- (which made concierge_tour) was already run: that function is dropped.
--
-- Three parts:
--   1. Where the tour's cards are stored (one more concierge_content row).
--   2. concierge_demo(): what someone sees after typing 1111 instead of a PIN
--      at the staff login (or in the room code box) - the welcome tour, then
--      the guest view. Nobody is signed in at that point, so anyone who
--      learns 1111 can call this. It therefore returns a fixed list of
--      blocks (a whitelist, so a block added later stays private until it is
--      added here on purpose) and strips the two private things on the way
--      out: wifi passwords (network names stay) and every front-desk
--      number. Withheld here in SQL, not hidden by the page. It takes no
--      input, so it cannot be steered at anything else.
--   3. Guest reviews become admin-only at the database. Until now any signed-
--      in staff account could read them through the API; only the screens
--      hid them. All staff can now sign in to Concierge, so the rule moves
--      to where it is enforced. Lexi asked for reviews to be hers and Rio's
--      only (2026-08), matching the admin gate concierge_feedback_months()
--      already has. Menu never reads this table (checked 2026-12-17).

-- 1. the tour's cards (the editor overwrites this on first save)
insert into public.concierge_content (key, value, last_reviewed) values
  ('tour', '{"cards": []}', null)
on conflict (key) do nothing;

-- 2. the 1111 preview: tour + guest view, minus passwords and numbers
drop function if exists public.concierge_tour();

create or replace function public.concierge_demo()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(c.key, jsonb_build_object(
           'last_reviewed', c.last_reviewed,
           'value', case c.key
             when 'wifi' then jsonb_build_object('networks', coalesce(
               (select jsonb_agg(jsonb_build_object('name', n.value ->> 'name'))
                  from jsonb_array_elements(
                    case when jsonb_typeof(c.value -> 'networks') = 'array'
                         then c.value -> 'networks' else '[]'::jsonb end) as n),
               '[]'::jsonb))
             when 'contact' then '{}'::jsonb
             else c.value
           end)), '{}'::jsonb)
  from concierge_content c
  where c.key in ('tour', 'welcome', 'wifi', 'contact', 'pool_hours',
                  'getting_around', 'key_info', 'house_rules', 'menu_card',
                  'request_items', 'request_config', 'feedback_config',
                  'layout');
$$;

-- Deliberately callable without signing in: this is the 1111 read path.
revoke all on function public.concierge_demo() from public;
grant execute on function public.concierge_demo() to anon, authenticated;

-- 3. reviews: admins only
drop policy if exists "staff read feedback" on public.concierge_feedback;
drop policy if exists "admin read feedback" on public.concierge_feedback;
create policy "admin read feedback" on public.concierge_feedback
  for select to authenticated
  using (exists (select 1 from public.staff s
                 where s.auth_uid = auth.uid()
                   and s.role = 'admin' and s.is_active));

-- Checks - each should come back as shown:
--   select has_function_privilege('anon', 'public.concierge_demo()', 'execute');  -- true (public by design)
--   select public.concierge_demo() -> 'wifi';      -- network names only, no "password"
--   select public.concierge_demo() -> 'contact';   -- {"value": {}, ...}
--   select policyname from pg_policies where tablename = 'concierge_feedback';    -- admin read feedback
