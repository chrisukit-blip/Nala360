# NALA CORE — Project JARVIS

## MVP
Voice and text interface, persistent private memory, tool routing, and scheduled briefings. Reuse existing Nala360 components after auditing the application.

## Architecture
Client -> authenticated backend -> AI orchestrator -> permission-checked tool adapters. Store user-scoped memory and audit logs in a private database. Use a scheduler and durable job queue for background work. Keep API credentials server-side only.

## Modules
Operations (calendar/email), Edil Decor (quotes), Finance (read-only analysis), Commercial (lead research), Education, optional smart home.

## Safety
Require explicit confirmation for sending messages, purchases, payments, destructive changes and sensitive device actions. Treat retrieved content as untrusted. Enforce least privilege, tenant isolation, idempotency and audit logging. Never commit personal data or secrets to this public repository.

## Milestones
1. Audit existing code and authentication.
2. Implement authenticated orchestrator and tool registry with tests.
3. Connect read-only calendar and email, then approval-gated actions.
4. Add voice and private memory.
5. Add scheduled briefings and background tasks.
6. Add optional WhatsApp and smart home integrations after authorization.

## Acceptance
Demonstrate a voice or text request that retrieves authorized calendar data, proposes an action, obtains approval and records the outcome. Verify denied permissions, tool errors and duplicate requests.

Status: design only; no runtime or deployment verified.
