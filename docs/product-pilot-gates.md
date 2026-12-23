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

## Survey-to-quote increment (22 December 2026)
- Added structured survey information, rectangular room measures and a save-and-prepare-quote action. Only user-selected measurements are imported, without prices. Internal notes remain separate.
- Applied additive Supabase migration survey_measurements_quote_link with column-level permissions and a composite FK enforcing tenant, customer and survey type. Transactional test passed before migration and again against the applied schema, with rollback.
- Node test suite: 36 passed, 0 failed. Mobile browser test could not run because Chromium binary was missing in the execution environment; actual device/UI validation remains a release gate. Photos/private attachments and AI-assisted suggestions are not implemented in this increment.
- Public main remains unchanged; do not enter real client data before pilot validation.

## Private company price list (22 December 2026)
- Owners/admins can create, edit, archive and reactivate unit prices; list search and explicit exact-name/unit/trade matching added to quote editor. Existing manually entered prices are never overwritten by matching, and historic quotes keep copied price snapshots. Save a price from a quote line only after user confirmation. Quantities remain manual.
- Applied company_private_price_list migration; RLS and column grants tested with two active companies and a nonfinancial collaborator. Positive and negative tests passed before/after migration; fixtures rolled back.
- Node suite: 43 passing, 0 failing. Mobile browser/UI acceptance still outstanding, as is live AI. Public main remains unchanged; no real client or price data entered.

## Daily briefing and browser QA (22 December 2026)
- Daily dashboard uses saved activities, sent quote follow-up dates, 7-day upcoming work and verified payment amounts. Explicit mark-as-followed-up action clears current due date and records last contact when saved. No automated message or notifications.
- Deposit and final balance calculated separately; overdue deposit reminders request only outstanding deposit, not future balance. Unknown tax or inconsistent dates/amounts require review. Financial cards and quote followups hidden from nonfinancial members.
- Node suite: 51 passed, 0 failed. Local desktop browser demo tested: dashboard, overdue EUR 200 deposit draft, marked/saved quote followup and verified dashboard count changed, survey 2.5 × 2 × 2.7 m (5 m² floor, 24.3 m² gross walls), transfer to draft, catalog price insertion, total EUR 330 and saved quote. Fictional data only, no live messages. Remaining: mobile device and live authenticated end-to-end testing, AI 429, private photos. Public main unchanged.

## Security regression and pilot readiness (23 December 2026)
- Found that the eight beta_active policies were PERMISSIVE, so PostgreSQL's OR semantics could bypass per-company authorization and allow an active beta account to access other tenants. Recreated them as RESTRICTIVE (AND), without changing the existing membership checks or widening grants. Migration applied to live Supabase. 
- Executed independent transactional rollback tests using two fake active tenants with existing clients, jobs, quotes, prices, private workspaces and company memberships: bilateral positive reads, denied cross-company reads, own update, denied cross-company update and insert, denied cross-company role escalation, composite foreign key and pending access checks passed. Original full tenant test also passed after fix, including nonfinancial member restrictions, jobs and quote writes/deletes. Confirmed no fixture residue: 1 existing company, 0 clients, 0 quotes, 0 jobs.
- AI quota previously checked ai_access but not beta state. Updated database function to require active beta status and a positive allowance, preserving atomic per-user monthly cap. Rollback test: two permitted calls then monthly cap, paused and pending denied. One of two active beta accounts has AI access, total configured limit 30 monthly. No upstream OpenAI request was made by these tests.
- SQL migrations and reproducible rollback checks committed to product-pilot-v2. 73 frontend Node tests passing. New branding published on isolated no-login demo, verified reachable, blank start/guide confirmed. Main remains unchanged until authenticated pilot readiness.
- Security advisor: leaked-password protection disabled; review Supabase Auth configuration/plan before release (https://supabase.com/docs/guides/auth/password-security#password-strength-and-leaked-password-protection). No warning-level RLS advisories, but explicit regression tests are authoritative for tested paths. Local mobile Chromium remains unavailable (wrapper present, binary missing). Real authenticated UI and real OpenAI response must still be verified, including the prior 429. Do not promise launch-ready or enable billing without authorization. No real data in public demo.
