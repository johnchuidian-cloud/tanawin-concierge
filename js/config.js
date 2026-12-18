// Tanawin Concierge — public client config.
// Concierge shares the MENU Supabase project so room access codes validate
// against the same `rooms` table (suite connection #6). The anon key is safe
// to ship: guests can only call concierge_bootstrap (which requires a valid
// room code) — there are no anon table policies on Concierge's tables.

const SUPABASE_URL = 'https://lkeuiquqogtevsgvaddf.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxrZXVpcXVxb2d0ZXZzZ3ZhZGRmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODMzNDIxNDUsImV4cCI6MjA5ODkxODE0NX0.nw_5E2F2OsQhT3DlRcigO8Vm9uYkgM80UqB7dMx5X8w';

// Public asset base for the swappable Sinagtala map + future content photos.
const ASSETS_BASE = `${SUPABASE_URL}/storage/v1/object/public/concierge-assets`;

// Where "Order food" hands off to (suite: Menu stays the ordering app).
// The room code is passed along so the guest never retypes it.
const MENU_URL = 'https://tanawin-menu.tanawinbnb.workers.dev';

const HUB_URL = 'https://tanawin-hub.tanawinbnb.workers.dev';

// Every reorderable section of the guest page, in the default order. The
// guest page and the editor's "Section order" block BOTH read this one list.
// They used to keep separate copies, and the editor's lacked 'requests' and
// 'feedback': when Lexi saved her order on 2026-09-01 those two cards were
// left out, so guests got them appended at the very bottom. Add a new section
// here and nowhere else.
const SECTION_ORDER = ['wifi', 'house_rules', 'requests', 'pool_hours',
  'getting_around', 'key_info', 'menu_card', 'contact', 'feedback'];

// Typed INSTEAD of a PIN at the staff login (or in the guest room code box):
// shows a new guest the welcome tour, then the guest view. Nobody is signed
// in; the guest view comes from concierge_demo(), which leaves out wifi
// passwords and front-desk numbers. No staff PIN is 1111 (John, 2026-12-17),
// and room codes are 6 digits, so it collides with neither.
const TOUR_CODE = '1111';

// The welcome tour's built-in cards. These are
// the built-in cards: the guest page falls back to them until the tour has
// been saved from the editor, and the editor's "Reset to the standard tour"
// restores them. `menu: true` draws a card as the pink food-menu link.
// The tour is public — anyone can open it without a room code — so no room
// codes, wifi passwords or phone numbers belong in it.
const DEFAULT_TOUR = [
  { ico: '📷', title: 'Your room card',
    body: "There is a card in your room with a 6-digit code on it. Scan the QR or type the code, and this page turns into your room's guest services." },
  { ico: '📶', title: 'Wifi without typing',
    body: 'Scan the wifi QR to join, or tap the password to copy it. **No need to ask us for it.**' },
  { ico: '🏡', title: 'Everything about the house',
    body: 'Pool hours, how to get around Sinagtala, house rules, check-out time. One page, kept current by us.' },
  { ico: '🛎', title: 'Ask for what you need',
    body: 'Towels, drinking water, bin clearing, or something that needs fixing. Send it from your room and we will bring it up. **Free for room guests.**' },
  { ico: '🍽', title: 'Food to your room', menu: true,
    body: 'Browse the menu, order from your room, and we will bring it up when it is ready.' },
  { ico: '💬', title: 'Before you go',
    body: 'Tell us how the stay went. It comes to us first, so we can put things right while you are still here.' },
];

// Who is signed in, and are they an admin? Reads the same public roster the
// login picker uses. This only decides what the PAGE shows; the database
// enforces the real rules (admin-only writes, admin-only reviews).
async function signedInStaff(db) {
  const { data: { session } } = await db.auth.getSession();
  if (!session) return null;
  const slug = String(session.user.email || '').split('@')[0];
  const { data } = await db.from('staff')
    .select('slug, name, role')
    .eq('slug', slug)
    .eq('is_active', true);
  const row = data && data[0];
  return row ? { ...row, isAdmin: row.role === 'admin' } : { slug, name: slug, role: null, isAdmin: false };
}
