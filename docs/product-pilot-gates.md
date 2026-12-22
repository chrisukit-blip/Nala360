# Nala360 — Product pilot gates (22 December 2026)

Scope: trades first; Edil Decor is the initial pilot. The work branch is product-pilot-v2, based on the currently published main (not the older divergent develop). Keep public main intact until review.

## Verified today
- Live database: transaction with fake active-beta users A, B and collaborator C, two companies and existing client/quote/job fixtures. Positive and cross-company checks for read/write, insert/delete, composite FK and finance permissions passed. Rolled back. See db/tenant-isolation-test.sql.
- Guided quote: 10 trades, 56 optional work items; no inferred quantities or prices. Duplicate and invalid selections skipped; incomplete lines labeled provisional. JavaScript syntax and 30 template assertions plus two action/validation checks exercised in a JS harness. Node tests provided; browser acceptance still required.

## Release blockers
- Mobile end-to-end QA with fictional records; onboarding, confirmed email, login/recovery, PDF and all menu paths.
- OpenAI upstream 429: diagnose API billing/quota before enabling AI; no additional spend authorized; deterministic guide available without model.
- Confirm beta authorization and roles for real testers; test pending/paused user, self-escalation, and workspace paths separately.
- Resolve version drift and old user-id adapter before reuse; review all code, accessibility, backup/restore and observability.
- Product acceptance: 4 weeks, >=1 quote/week, >=30% median time improvement vs two timed manual quotes, >=90% timely reminders, <=5% AI operations manually corrected for actual errors. Baseline still to collect. Do not alter thresholds.
- Invoice only draft until fiscal review and integration approved; no outbound message without explicit confirmation.
- Voice, WhatsApp, phone, subscriptions and store publication deferred until core proven and cost/privacy reviewed.

Next: complete guided survey-to-quote flow (measurement entry and missing facts), daily dashboard follow-up, pilot QA, then AI structured proposals with validation and approval. No real customer information in public demo.
