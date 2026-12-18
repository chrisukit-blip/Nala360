# Access and demo validation

- Self-service email/password signup, recovery and confirmation callback added. Supabase public settings confirm email signup enabled and autoconfirm disabled; email delivery and redirect URL have not been verified. Hosted default SMTP may restrict delivery to team members. Configure a verified sender and allowlist the exact app URL before public rollout. Do not disable email confirmation.
- `?demo=1` runs a fully separate in-memory demo. Local CRUD adapter tested: no API calls, seed restored on exit/re-entry, all printouts marked demo. AI is replaced by explicitly labeled guided questions, not a simulated AI response.
- Existing approved account remains the only account with AI access. OpenAI upstream HTTP 429 remains unresolved. No new spending authorized.
