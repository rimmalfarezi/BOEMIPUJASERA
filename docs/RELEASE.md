# Security review and release gates

Status: **alpha; DO NOT deploy for live customer payments.** This is a design/source review, not a penetration test or certification.

## Controls present in source
- RLS enabled on all 19 application tables, explicit grants, tenant predicates, composite foreign keys.
- Server protected route manager profile check; role/member lookups in DB; no frontend role trust.
- Checkout and payment RPC atomicity, server pricing, stock row locks, idempotency keys.
- No public service role key; QR hash + guest ownership + short-lived session.
- Private Realtime receives only invalidation payload, not entire records. Public channels must be disabled in dashboard. Cached permissions must be tested, including suspension and reassign.
- Storage public food images only, scoped writes, MIME/size constraints. Review file signature validation and orphan cleanup; don't put payment evidence in public bucket.
- Security headers, React escaping, limited input checks, rate limits per identity, CAPTCHA integration, CSV formula escaping.

## Remaining high priority risks / work
- Execute all SQL on a new staging DB; review RLS with direct malicious API calls, RPC grants, storage, advisor findings, realtime cached membership, concurrent changes, lock deadlocks and retry behavior. Rate limit is currently per user; implement edge/IP and abuse controls to protect public QR and guest creation. Validate JWT revocation for suspended accounts and force disconnect sensitive channels. Implement MFA/step-up for admin and reassign/refund. Add CSP and formal CSRF/security header review; Server Actions default origin checks do not replace security testing.
- Finish SQL audit coverage for menu/catalog/expense/stock/admin operations, immutable expense workflow, complete notifications, payment allocation policy, order quote changes and receipts.
- Reports limit 1,000 rows; flagged partial results are unsuitable for accounting. Implement full aggregation SQL, pagination, business timezone setting, report filters, category/menu/hour analysis and XLSX export. No net-profit metric without HPP.
- Validate package versions, real lockfile, supply-chain audits, generated types, successful build, visual/browser and integration tests. Finish remaining feature list in README. No staging or production project has been modified by this archive.

## Deployment guide
1. Create separate Supabase projects for dev/staging/production. Use independent credentials, Turnstile sites, Auth redirect origins and environment files. Do not share secret keys. Review migrations and use staging first. Obtain a verified backup before production migration; no destructive reset.
2. Initialize a private GitHub repo after successful dependency resolution: `git init`, `git add .`, `git commit -m "BOEMI alpha foundation"`; create a remote repository and push after verifying `.env.local` and account secrets are ignored. Commit genuine lockfile, not an empty/synthetic lockfile.
3. CI: Node 22, `npm ci`, `npm run lint`, `npm run typecheck`, `npm run test`, `npm audit`, `npm run build`; separate Playwright staging job with CAPTCHA testing settings and real auth/DB. Do not expose production secrets in previews. Enable branch protection.
4. Vercel: use Pro or another plan allowing commercial usage, not Hobby. Import GitHub project, set Node version, provide public Supabase URL/publishable key and Turnstile site key for each environment. Keep provisioning secret only in secure local script. Configure approved domains and exact Auth redirects, HTTPS, monitor quotas and errors. Verify private-only Realtime.
5. Production migration and deployment only after successful staging acceptance and operator approval. Create production tables/QR and actual menu manually; never run demo seed. Print QR after real domain is known. Test five accounts and first controlled order before opening.

## Backup and restore
Set an appropriate Supabase backup/PITR plan and retain periodic database dumps plus separate backups of Storage object bytes; database backup metadata does not contain actual Storage object bytes. Keep backups encrypted and access restricted. Verify the backup is complete (schema/data, auth accounts, settings, storage) and perform restoration to a separate recovery project, not the live database. Reconcile payments and sequences, recreate environment-specific secrets/redirects and rotate QR tokens if needed. Choose RPO/RTO with owner before release. Consult current Supabase backup docs and CLI commands for your plan.

## Official references consulted
- Next.js support: https://nextjs.org/support-policy
- Next.js npm release: https://www.npmjs.com/package/next?activeTab=versions
- Supabase changelog: https://supabase.com/changelog.md
- SSR: https://supabase.com/docs/guides/auth/server-side/creating-a-client
- Anonymous Auth: https://supabase.com/docs/guides/auth/auth-anonymous
- Private Realtime: https://supabase.com/docs/guides/realtime/authorization
- Broadcast: https://supabase.com/docs/guides/realtime/broadcast
- Vercel Hobby restrictions: https://vercel.com/docs/plans/hobby
