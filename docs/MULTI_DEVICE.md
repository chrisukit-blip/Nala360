# Multi-device NALA

Approved product direction: smartphone, computer and home share one synchronized assistant identity.

Cloud core: authenticated API, user-scoped conversation and memory store, device registry, event stream, durable jobs, permission and approval service. All clients use the same account. Device credentials are revocable and scoped. Secrets and private data remain outside the public repository.

Mobile: Android-first voice/text client, push notifications, camera input; wake-word/background listening subject to OS restrictions and explicit consent.
Desktop: local companion with scoped file and application tools; operating system to be confirmed. No unrestricted shell or remote control by default.
Home: optional Home Assistant integration and voice satellites; explicit microphone controls, local wake-word where supported, confirmation for sensitive actions.

Implementation order: audit existing application; authenticated cloud core and synchronization; mobile; desktop; home. Test cross-device conversation continuity, revocation, offline recovery, duplicate action prevention and approval routing.

Status: approved product direction; architecture proposal only, not implemented or deployed.
