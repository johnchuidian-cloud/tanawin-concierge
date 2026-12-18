# Tanawin Concierge

Guest-facing services hub for **Tanawin Bed & Breakfast** (Sinagtala, Brgy Tala,
Orani, Bataan). Reached by a QR code in each room; the front door for guests —
information first, requests second, with food ordering handed off to the Menu app.

Part of the Tanawin family: **Finance**, **Kitchen**, **Hub**, **Menu**,
**Payroll**, **Concierge** (this app).

## Screenshots

Everything shown is made-up data: the rooms, access codes, wifi network and
password, phone numbers, staff and guest reviews are invented, and the map
is a placeholder. Captured from the real app pages running against an
in-memory stand-in for the database.

<table>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/01-guest-welcome.png" width="200" alt="Welcome card and wifi with a scan-to-join QR"><br><sub>Welcome card and wifi with a scan-to-join QR</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/02-guest-requests.png" width="200" alt="Guest requests with live "My requests" status"><br><sub>Guest requests with live "My requests" status</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/03-guest-request-sheet.png" width="200" alt="Room-items request sheet"><br><sub>Room-items request sheet</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/04-guest-map.png" width="200" alt="Directions and the map marker"><br><sub>Directions and the map marker</sub></td>
  </tr>
  <tr>
    <td align="center" valign="top"><img src="docs/screenshots/05-staff-editor.png" width="200" alt="Staff editor: guest feedback inbox"><br><sub>Staff editor: guest feedback inbox</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/06-staff-section-order.png" width="200" alt="Staff editor: section order"><br><sub>Staff editor: section order</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/07-room-cards.png" width="200" alt="Room-card printer"><br><sub>Room-card printer</sub></td>
    <td align="center" valign="top"><img src="docs/screenshots/08-room-card-poster.png" width="200" alt="Printable room card"><br><sub>Printable room card</sub></td>
  </tr>
</table>

## Phase 2 — Guest requests (live)

Room guests (dining codes rejected) submit towel changes, bin clearing, room
items (Lexi-editable list, tap-checklist + quantity steppers, specify-boxes
for utensils/appliances/others) and problem reports (description only: photo attachments were removed at
the owner's request), all free, capped at 10/room/hour server-side. Requests land interleaved with
food orders in **Menu's** `/staff` dashboard (suite connection #7 — Menu may
update these rows; the queue, alerts and the 10-minute escalation push are
Menu-side). Status model: new → acknowledged → done (+cancelled) — plain
words, deliberately not the food lifecycle. Out-of-hours submissions queue
with an explicit "staff are back at 7am" message (hours in the
`request_config` content row). Guests track their tickets under "My requests"
(localStorage uuids + the `concierge_request_status` peephole).

## Phase 1 — Tanawin Info

| Surface | File | Who | Auth |
|---|---|---|---|
| Guest info | `index.html` | Guests | 6-digit room access code (same codes as Menu) |
| Content editor | `staff.html` | Admins (Lexi) | Menu's staff login (name + PIN) |
| Staff view | `staff.html` | All other staff | Same login; switch to guest view / welcome tour, no editing |
| Welcome tour + guest preview | `index.html?tour=1` | Anyone with 1111 | None: no passwords or phone numbers in it |

Guest content: wifi (with tap-to-copy + scan-to-join QR), Sinagtala pool hours,
getting-around directions + swappable map, key facts (staff hours, last call,
breakfast, checkout), front-desk contact buttons, house rules, and a hand-off
link to the Menu app that carries the room code so guests never retype it.

**Formatting:** any text field accepts Telegram-style inline markers,
rendered safely (no innerHTML): `**bold**`, `__italic__`, `++underline++`.

**Room cards (`cards.html`):** staff-side poster printer (handoff §8). Pick a
room → landscape card with the wifi QR (network selectable) and the room's
`?code=` deep-link QR → browser print dialog at exact paper size. A3 is the
default (the size of the frames in the rooms); short bond is one tap away for
a printer that cannot take A3. This is what makes code rotation routine:
change a code, print a fresh card. Reads `rooms` under the staff session;
codes never leave the authenticated page.

**Staff preview:** every staff member can sign in (since 2026-12-17; admins
only before). Admins land in the editor, everyone else in a staff view. The
"👁 Guest view" button switches to `/?preview=1` in the same tab, which reuses
the login session to render the guest view exactly as guests see it, plus a
bottom banner with "Back to staff view". Without a staff session the flag is
inert and falls through to the normal code gate, so guests can never reach or
even detect it. Room cards and the reviews archive send non-admins back to the
staff view; reviews are admin-only in the database too (`db/009`).

**Welcome tour + 1111 preview:** at the staff login, tap any name and type
`1111` instead of the PIN (also works in the guest room code box). Nobody is
signed in: it opens the welcome tour, a few cards introducing the Concierge
and Menu, then "See the guest view", the real guest page with a "Done" bar.
That view comes from `concierge_demo()` (`db/009`), which returns a fixed
list of blocks and strips wifi passwords and every front-desk number in SQL,
because anyone who learns 1111 can call it. Signed-in staff who open the tour
get the full guest view after it instead. Admins edit the tour cards in the
editor's "Welcome tour" block; until that is saved, or before `db/009` has
been run, the built-in cards in `js/config.js` show.

Phases 2 (requests + combined staff queue in Menu's dashboard) and 3 (Tala
Massage, adventure tickets) come later — see the build handoff.

## Stack

- Vanilla HTML/CSS/JS multi-page site — **no build step**. Supabase JS via CDN.
- **Shares the Menu Supabase project** (`lkeuiquqogtevsgvaddf`) so room codes
  validate against the same `rooms` table and staff use the same logins.
  Discipline: every Concierge table is prefixed `concierge_`; Concierge never
  writes to Menu's tables (it only reads `rooms`, inside a security-definer RPC).
- Deploys as a Cloudflare Worker with static assets from `main`
  (`tanawin-concierge.tanawinbnb.workers.dev`). Multi-page: `wrangler.jsonc`
  deliberately does NOT set SPA fallback.

## Database

Migrations in `db/`, applied via the Supabase management API:

- `001_concierge_content.sql` — `concierge_content` (one row per content block,
  jsonb value + `last_reviewed`), admin-only RLS writes, the
  `concierge_bootstrap(access_code)` RPC (validates the room code AND returns
  all content — guests have no table access), the public `concierge-assets`
  bucket (map image, admin-only writes), and seed content from the 2026-08-05
  handoff.

Wifi credentials and front-desk numbers are **never committed** — they're
entered in the staff editor (or SQL editor) and live only in the database.

## Content staleness — the standing rule

Most of what Concierge displays belongs to other people (Sinagtala's pool hours
and prices, Tampay's list) — a wrong price on a screen is worse than a wrong
price on paper. Therefore:

- Nothing third-party is hardcoded; it all lives in `concierge_content`.
- Every block carries a `last_reviewed` date; third-party blocks show guests a
  quiet "as of [date] — confirm at the front desk" note.
- **Lexi owns content reviews (admin-only), on a quarterly cadence.** The
  editor's "Mark reviewed today" button exists for exactly this.

## Local dev

Serve the folder statically on port 3600, e.g. `npx http-server -p 3600 -c-1 .`
— nothing to build. Testing against the live DB: use **Glamping Tent 1** (the
designated test room) and clean up anything you create.
