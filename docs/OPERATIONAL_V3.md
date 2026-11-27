# v0.3.0 — operational update

Install after v0.1.1, v0.2.0 and v0.2.1. Apply the additive SQL migration before deploying the frontend. The hosted BOEMIPUJASERA project already has this migration under remote version 20261127151035, name boemi_operational_v3. Do not re-run it there. Local and remote migration histories were already different; reconcile before CLI db push.

- QR entry automatically opens the table session after CAPTCHA verification and replaces the URL with /menu. The existing QR URL and token remain valid; no rotation is needed.
- Customers choose one payment preference per checkout, propagated to every child outlet order. Payment itself remains per outlet. Legacy checkout RPC remains available for backward compatibility. POS can omit preference. No actual money is collected automatically.
- Super admin can attach a separate official static QRIS image in /admin/outlets. The bucket is public for customer viewing; only admin may insert and assign images. No images are installed initially. Verify destination merchant name with the payment app before publishing a QRIS. Never use synthetic QRIS images. Previous images are retained; storage cleanup can be implemented later.
- Status dropdown offers forward-only transitions and valid cancellation/rejection. Skipping stages requires confirmation and calls each original transition within one transaction; history and audit remain intact. Payment is independent. Stale status is rejected.
- Menu search, filters, form feedback, mobile number inputs, and gross/refund/net chart with zero days for bounded ranges. Reporting limits remain 1,000 rows.

## Verification
Syntax checking and pure domain assertions are run locally in the packaging environment. Full dependency-based lint, typecheck, Vitest, build, Android testing and browser-based checkout still require the user environment. Hosted migration and grants verified; security advisor warnings remain (authenticated definer functions and anonymous auth policies, leaked password protection). Do not treat as production-certified.

## Acceptance
1. Existing QR -> CAPTCHA -> outlet directory -> outlet menu. Check invalid QR and retry.
2. Test cash and QRIS separately, single and multi-outlet. Verify requested_method stored on each child, order unpaid until merchant confirms; old orders still load.
3. Confirm QRIS displays correct outlet after admin uploads and validates official images. Before images exist customer is instructed to ask merchant.
4. Choose Ready directly after Pending, confirm intermediate history; attempt stale/unauthorized changes and cancellation with reason. Verify customer tracking via Realtime.
5. On Android, create/edit product, search/filter, adjust stock, check failures preserve inputs; check chart modes and no-payment state. Test existing login hotfix.
