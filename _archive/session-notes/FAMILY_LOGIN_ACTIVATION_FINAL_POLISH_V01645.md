# JOVX Member v0.16.45 — Family Login & Activation Final Polish

Base: v0.16.44 Card Activation Flow Fix RC.

## Scope
- Family member login and first-time family activation UX only.
- No Supabase schema, Edge Function, auth contract, or family business-rule changes.

## Changes
- Dynamic screen title per tab: family login vs. family account activation.
- Existing-account login polished into a compact premium card.
- Login PIN now supports show/hide and 6-digit input constraints.
- Primary login action stays above the Android keyboard while typing.
- First-time activation split into two visual steps:
  1. FAM invite code + invited phone.
  2. Full name + new PIN + PIN confirmation.
- Step 1 intentionally uses “Continue”, not a fake server-side “Verify” action. The existing backend validates the invite atomically during final activation.
- Step indicator and edit/back path added.
- Activation PIN fields support show/hide and strict 6-digit input.
- Activation validation errors that belong to invite identity automatically return the user to step 1.
- Clear handling retained for invalid/expired/used invite, phone mismatch, inactive primary membership, registered phone, weak PIN, locked account, network errors, and rate limits.
- Consistent JOVX premium cards, spacing, error surfaces, and keyboard-safe actions.

Version: 0.16.45+1645
