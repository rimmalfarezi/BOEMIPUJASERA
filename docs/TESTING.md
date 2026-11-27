# Testing report — 0.1.0

Executed in authoring environment:
- Node 22.16.0, npm 10.9.2.
- TypeScript transpile syntax diagnostics: 49 TS/TSX files, zero errors before last UI change (rerun recorded below).
- Native domain/report assertions using actual transpiled modules: 10 passed (parent status, transitions, payment arithmetic, CSV escaping, timezone, chart aggregation).
- JS parse: provisioning, env check, service worker passed `node --check`.
- `npm run env:check`: correctly failed because no real project env values were supplied.
- `npm install --package-lock-only --offline --ignore-scripts --no-audit --no-fund`: failed ENOTCACHED; DNS also unavailable. No lockfile fabricated.

Not executed: full dependency installation, ESLint, full TypeScript typecheck, Vitest, Playwright, Next production build, Supabase migration execution, Realtime subscriptions, RLS negative tests, Storage integration and actual deployment. No SQL execution engine or Supabase CLI in authoring runtime. Do not infer that integration passes from syntax checks.

## Staging checklist

Run `supabase/tests/tenant_smoke.sql` in an isolated staging database after seeding/provisioning; it verifies POS checkout, exact retry, cross-outlet POS rejection, cross-outlet status/payment rejection, and RLS child read restriction. The test rolls back records, but identity sequences can advance. It has not been executed. Then complete:

| Scenario | Expected result | Status |
|---|---|---|
| All five logins + invalid password + suspended merchant | Correct dashboard / denied | Not run |
| Anonymous Auth CAPTCHA and password recovery | Only legitimate flows; no account enumeration | Not run |
| Valid, expired, rotated, inactive or malformed QR | Valid session only | Not run |
| One and four-outlet checkout | Exactly one parent; N children; correct snapshots | Not run |
| Forged prices, item ids, modifiers, quantity | Reject invalid choices; never use client totals | Not run |
| Two clients request final stock simultaneously | One succeeds; other fails atomically | Not run |
| Same key same payload; same key different payload | Existing id; conflict | Not run |
| Guest A reads Guest B / Merchant A reads Merchant B | Denied; test direct REST/RPC | Not run |
| Merchant A subscribes Merchant B; suspended user existing channels | Denied; cached channel behavior reviewed | Not run |
| Network loss mid-checkout | No false success; same payload retry | Not run |
| Status transitions & refunds | Valid transitions; correct balance/restock | Not run |
| Partial payment and overpayment | Correct balance; reject overpayment | Not run |
| Upload invalid type, >5MB, wrong outlet folder | Denied; allowed valid image | Not run |
| Report totals vs SQL independently | Exact receipts minus refunds; no double counting | Not run |
| CSV injection / spreadsheet opening | Formula neutralization | Native unit pass only |
| Mobile/tablet/desktop, keyboard, contrast | Usable and accessible | Not run |
| PWA offline checkout | No caching sensitive data/no phantom transaction | Not run |
| Load test, query plans, backup restore | Meets chosen service target | Not run |
| Dependency audit, lint, typecheck, build | Pass without suppressing real issues | Not run |
50 TS/TSX files checked; 0 syntax diagnostics
