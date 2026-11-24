# JOVX Admin v0.12.32+153 — Dukan Launch Readiness

Focused launch-readiness pass for **دكان الحارة**.

## Admin changes
- New readiness card shows:
  - internal store state
  - pickup-address readiness
  - active product count
  - orderable product count (active + priced + in stock)
  - active JOVX delivery-zone count
- The "استقبال الطلبات" switch stays disabled until readiness is complete.
- Backend independently enforces the same launch gate, so the UI cannot bypass it.
- Grocery product status values now match the DB contract: `draft / active / paused / archived`.
- Product units now match the DB contract, including canonical `g` instead of invalid `gram`.
- Added Arabic labels for paused/inactive/attention statuses.

## Safety
- Turning the store inactive also closes order intake.
- No production products, stock, pickup address, or delivery zones are modified by this RC.
