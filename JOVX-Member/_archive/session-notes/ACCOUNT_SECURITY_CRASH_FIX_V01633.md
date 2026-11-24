# JOVX Member v0.16.33 — Account Security Crash Fix

- Fixes the Debug assertion `_dependents.isEmpty` triggered after rotating the recovery code.
- The current-PIN TextEditingController now belongs to the dialog State and is disposed only in the widget lifecycle.
- Recovery-code copy feedback is local to the dialog instead of using ScaffoldMessenger from the dialog context.
- Security copy polished to Arabic.
- No backend changes.
