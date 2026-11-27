# Architecture and database contract

## System design

Browser → Next.js App Router / Server Actions → Supabase Auth + RLS → Postgres transactional RPC. Browser Supabase client uses a publishable key for Realtime and public photo upload (RLS-enforced). No service key needed by web runtime; provisioning script only. Auth identity (`auth.uid()`) is established by verified session. Tenant permissions are stored in `profiles` and `outlet_members`, not editable JWT user_metadata.

Business rules: customer guest identity owns individual sessions and orders; table QR identifies a location only. QR token is 256-bit random, SHA-256 hash stored in table. Sessions expire in four hours (default design choice), admin may close or rotate. All transactions use UTC timestamps; reporting display uses Asia/Jakarta. All money is whole integer IDR. No customer-declared payment can mark an order paid. Parent order stores initial gross total; child cancelled/rejected obligations become zero. Refunds are separate immutable payment rows. Repeated checkouts are scoped by authenticated actor and UUID; exact payload must match. Menu prices and modifier options are resolved in DB, row locks protect tracked stock; snapshots survive later catalog edits. Cancellation allowed before preparation, with outstanding payments refunded first. This policy is an MVP choice, requires owner review. No discount support yet. Positive payment cannot exceed remaining order value. Customer UI estimates are not binding prices; final displayed total may change at checkout. Add explicit re-confirmation of changed quotes before live use.

## ERD (Mermaid)

```mermaid
erDiagram
  AUTH_USERS ||--o| PROFILES : profile
  PROFILES ||--o{ OUTLET_MEMBERS : belongs
  OUTLETS ||--o{ OUTLET_MEMBERS : tenant
  DINING_TABLES ||--o{ TABLE_SESSIONS : location
  AUTH_USERS ||--o{ TABLE_SESSIONS : guest
  TABLE_SESSIONS o|--o{ ORDERS : context
  AUTH_USERS ||--o{ ORDERS : owns
  ORDERS ||--|{ OUTLET_ORDERS : splits
  OUTLETS ||--o{ OUTLET_ORDERS : fulfills
  OUTLETS ||--o{ MENU_CATEGORIES : catalog
  MENU_CATEGORIES ||--o{ MENU_ITEMS : contains
  MENU_ITEMS ||--o{ MODIFIER_GROUPS : choices
  MODIFIER_GROUPS ||--o{ MODIFIER_OPTIONS : options
  OUTLET_ORDERS ||--|{ ORDER_ITEMS : contains
  MENU_ITEMS ||--o{ ORDER_ITEMS : snapshot
  ORDER_ITEMS ||--o{ ORDER_ITEM_MODIFIERS : snapshot
  OUTLET_ORDERS ||--o{ PAYMENTS : ledger
  OUTLET_ORDERS ||--o{ ORDER_STATUS_HISTORY : history
  OUTLETS ||--o{ EXPENSES : ledger
  MENU_ITEMS ||--o{ STOCK_MOVEMENTS : inventory
  OUTLETS ||--o{ NOTIFICATIONS : alerts
  AUTH_USERS ||--o{ AUDIT_LOGS : actor
```

## Data dictionary

| Table | Grain / core attributes | Access |
|---|---|---|
| profiles | One manager user; role, active | Own/admin read |
| outlets | One outlet; name, slug, prefix, active/open | Active catalog public; manager/admin settings RPC |
| outlet_members | User + outlet unique membership | Own/admin read; admin assignment RPC |
| dining_tables | One table; number, hashed QR, active | Admin only, hash not granted to API |
| table_sessions | One guest/table visit; expiry, closed_at | Owner/admin; open/close RPC |
| menu_categories | Outlet + category | Public active outlet catalog; scoped writes |
| menu_items | Outlet + menu; category, integer price, stock nullable, photo path | Public active menu; scoped writes, tracked stock RPC |
| modifier_groups | One group per menu item; min/max | Public eligible menu; scoped writes |
| modifier_options | One choice per group/item/outlet; price, active | Public active choices; scoped writes |
| orders | One checkout; guest, session, original payload, reference, total | Owner/admin read, checkout RPC insert |
| outlet_orders | One parent/outlet pair; status, total, table/customer snapshot | Owner/tenant/admin read, state RPC |
| order_items | One ordered menu line; name/category/price/qty/note snapshot | Child-authorized read |
| order_item_modifiers | One selected option snapshot | Child-authorized read |
| payments | One confirmed receipt/refund; amount, method, actor, request id | Tenant/admin read; customer aggregate RPC |
| expenses | One recorded expense | Tenant/admin read and insert |
| stock_movements | One tracked stock delta | Tenant/admin read |
| notifications | One child-order notification record | Tenant/admin read |
| order_status_history | One status event per child | Child-authorized read |
| audit_logs | One sensitive RPC event | Admin read |
| app_settings | Key/value | Admin read; reserved for later settings UI |

Composite foreign keys protect category/item/group/child/outlet ownership. Security definer functions have explicit authorization, empty search_path and qualified application schemas; exposed RPC execute restricted to authenticated role. PostgreSQL function grants must be checked on a real instance.

## Status machine

pending → accepted → preparing → ready → delivered → completed. pending may be rejected/cancelled; accepted may be cancelled. Terminal states cannot reopen. Parent status derived from slowest noncancelled child; all cancelled/rejected = cancelled. Payment state derived independently from receipts/refunds, not kitchen completion. A full refund and cancellation may require UI to show both voided and refunded amount. The implementation does not support chargebacks or automatic settlements.

## Folder layout

`app` routes and actions, `components` UI, `features` cart store, `lib` contracts/domain/auth/Supabase/reports, `supabase/migrations` SQL schema and RPC, `supabase/tests` integration smoke, `scripts` provisioning and checks, `tests` Vitest/Playwright, `public` static assets and offline service worker, `docs` architecture/testing/release.
