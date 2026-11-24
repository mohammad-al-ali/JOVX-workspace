# JOVX v0.16.53 — Deterministic Shell Tab Routing

- Replaced transient notification shell-tab ValueNotifier routing with a direct GlobalKey bridge to AppShell.
- Cold-start tab destinations are retained until AppShell mounts.
- `destination_opened` is only reported after AppShell confirms the requested tab became active.
- Fixes external notification taps that were correctly decoded as Store/Partners/Card/Profile but visually remained on Home.
