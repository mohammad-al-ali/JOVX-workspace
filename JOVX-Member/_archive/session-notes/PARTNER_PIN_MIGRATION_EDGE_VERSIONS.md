# Partner PIN Migration Edge Versions

Deployed to the active JOVX Supabase project for v0.17.14:

- `internal-partner-login` — v6 — SHA-256 `7822e60259f7a35cd5709878997d3399be8e9584155da63e415a5d6a2b4eb95f`
  - Existing `temporary` flow preserved.
  - `legacy` partner PIN state now also requires a secure permanent PIN before a partner session is returned.

- `partner-first-login-pin` — v5 — SHA-256 `913ecaccabd6509512bfa56a6eff30908457b8f3b66a1334fe5256baefbc66f7`
  - Accepts both `temporary` and `legacy` migration states.
  - Final state is `permanent`; weak PIN protection and one-time setup token controls remain enforced.

Unaffected transaction endpoints:
- partner-verify-scan v3
- partner-quote v2
- partner-transaction v3
- partner-reversal v2

## First activation correction — 2026-09-09

- `internal-partner-activate` — v5 — Active
  - New accounts record the partner-selected PIN immediately as `permanent`.
  - `partner_pin_changed_at` and `internal_auth_accounts.pin_changed_at` use
    the same activation timestamp.
  - One-time activation claim, phone/IP rate limits, weak-PIN rejection, and
    the generic `ACTIVATION_FAILED` response remain intact.
  - Source snapshot:
    `backend_snapshots/current/internal-partner-activate-v5/index.ts`.
