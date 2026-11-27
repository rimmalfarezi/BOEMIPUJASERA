# BOEMI v0.2.0 — UI & performance preview

Base: v0.1.0 ZIP with v0.1.1 lint patch applied. The live Storage RLS hotfix v0.1.2 is independent and is not re-run here.

## Changes
- Responsive customer header and bottom navigation; manager-only desktop workspace and mobile drawer/quick navigation; active links and keyboard focus.
- Outlet cards with consistent visual identities, searchable menu with native modal/bottom sheet, live cart quantity/price, accessible empty states, clear QR requirement.
- Admin/merchant quick links, compact menu edit panels, Indonesian order/payment status badges, kitchen horizontal lanes, POS search and quantity validation, payment/status submission feedback, QR preview and deferred QR library loading.
- Realtime fallback fetch only when channel is disconnected; debounce/coalescing; background refresh skipped; reconnect refetch; release channel, timers, listeners, AudioContext and oscillator nodes. One shared clock for all mounted kitchen wait-time badges. Audio remains an alert for change events, not exclusively new orders.
- Lazy/async menu images with stable aspect ratio. New photos over 300 KB are optionally resized to 960px and encoded WebP if supported and smaller. Existing photos are unchanged. Bitmap and canvas are released; no external image optimizer.
- Client-side report pagination (20 rows), search, full loaded CSV and print; animation disabled for chart data updates. Payment summary RPC requests are bounded at 8 concurrently, but still one RPC per child order. Server result limits remain as before.
- No dependency changes; no new external fonts or animation packages. CSS transitions and reduced-motion support.

## Safety and limitations
Existing SQL migrations, server authorization, QR checkout requirement, transaction RPCs, environment, dependencies, lockfile and Supabase production data are unchanged. The label v0.2.0 is a patch release label, not a package.json version bump. This is not a production release. No browser memory profiling or device benchmark was possible; performance improvements are code-level, not measured reductions. Existing database rows, images and uploaded files are not migrated or deleted. Full database-driven integration/E2E is still pending. No production seed or data mutation performed. Existing browser support assumes modern Chromium/Android Chrome; native dialog and safe-area behavior need device tests. QR generation still uses current origin; generate permanent QR codes from the final HTTPS host.

## Verification here
- TypeScript transpile syntax diagnostics: pass.
- Dependency-free domain/report assertions: pass.
- npm registry DNS unavailable: full dependency install/lint/typecheck/Vitest/Next build/Playwright cannot run in this environment. No claims of device rendering or memory benchmark.

## Apply from existing project (with v0.1.1 applied)
`git apply --check BOEMI-v0.2.0-ui-performance.patch` then `git apply BOEMI-v0.2.0-ui-performance.patch`.
Use the actual path of downloaded patch. Do not remove node_modules, .env.local, or package-lock.json.

## Local acceptance checklist
- npm run env:check; npm run lint; npm run typecheck; npm run test; npm run build.
- npm run dev; inspect `/`, `/menu`, `/cart`, `/checkout`, `/login` at 360, 390, 768 and 1366px. No horizontal document overflow, bottom nav visible, keyboard and modal accessible.
- Admin and each merchant: verify active menu, drawer, cards, category/edit/photo, QR create and rotation (do not rotate live QR), kitchen lanes and status actions, POS and report filters/CSV.
- DevTools Network: connected Live page should not refresh every 15s without events; disconnect/reconnect and verify fallback and resync. Switch pages repeatedly; verify channels/listeners are removed and heap stabilizes after GC, not just one screenshot.
- Use staging/test data for checkout one/four outlets, duplicate checkout, payment/refund, inventory, Realtime, and cross-outlet denial tests. Never record fictional payments in production.
- npm run test:e2e after installing Playwright browsers if needed; new mobile smoke test checks bottom navigation and disabled checkout without a table session.
