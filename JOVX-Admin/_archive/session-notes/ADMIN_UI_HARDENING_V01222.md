# JOVX Admin UI Hardening — 0.12.22+143

Baseline: 0.12.21+142.

Scope:
- Members hub: compact structure and live overview counters; verified no duplicated routes in this baseline.
- Dashboard: hierarchy changed to morning status -> attention -> today metrics -> general status; smaller hero and stronger general summary.
- Operations: priority-sorted command center with count badges beside titles and states: urgent / needs follow-up / normal.
- Partners & commerce: compact cards and live partner-status summary; reuses freshly loaded partner rows when opening the partner list.
- More: removed redundant role card, compacted tiles, Arabic audit label, removed internal UI-build label.
- Release gates: aligned expected version with 0.12.22+143.

Not changed:
- Firebase configuration.
- Android application ID.
- Backend contracts or migrations.
- Delivery/payment state machines.
- Production Hold.
