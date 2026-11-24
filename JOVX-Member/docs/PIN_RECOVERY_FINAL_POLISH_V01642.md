# JOVX Member v0.16.42 — PIN Recovery Final Polish

## Scope
Reworked the member PIN recovery screen into a focused two-stage flow without changing the backend reset contract.

## UX changes
- Stage 1: member/phone identifier + saved recovery code.
- Stage 2: new six-digit PIN + confirmation with show/hide controls.
- Clear 1/2 → 2/2 progress treatment.
- Keyboard-safe scrolling keeps the active action reachable.
- Recovery code input is normalized to `RC-XXXX-XXXX-XXXX` when possible.
- Server-side invalid recovery returns the user to stage 1.
- Success state clearly exposes the newly rotated recovery code, copy action, and mandatory saved-code confirmation.
- Lost-recovery help is reduced to a single support action.

## Security behavior preserved
The deployed `internal-member-reset-pin` function performs recovery validation and PIN reset atomically. There is no verify-only endpoint, so stage 1 intentionally performs input/format validation only. The app does **not** fake a server verification step and does not alter the backend/API contract.

## Version
`0.16.42+1642`
