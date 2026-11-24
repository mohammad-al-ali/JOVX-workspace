# JOVX Member v0.17.4 — Payment / Financial State Hardening

Base: v0.17.3 State Machine Hardening.

## Member-visible changes
- Dukan Al Hara order model now consumes explicit `payment_method`, `payment_status`, and `paid_at` from the backend.
- Orders show whether Cash on Delivery is still uncollected or has been collected.
- Current grocery checkout remains delivery-only / Cash on Delivery only.

## Shared backend changes
- Live migration `20260828004054 payment_financial_state_hardening_v1`.
- Live migration `20260828004321 courier_settlement_write_guard_v1`.
- Live migration `20260828005309 payment_financial_fk_indexes_v1` adds covering indexes for new settlement FKs.
- Grocery delivery finalization explicitly confirms COD payment and writes an immutable financial ledger.
- Delivery fee split is explicit for JOVX Delivery: courier earning + JOVX fee; free-delivery shortfall is tracked as JOVX subsidy.
- Courier settlement jobs are claimed atomically and cannot be counted twice.

## Verification
Rollback E2E used 17,000 SYP goods + 5,000 SYP delivery:
- payment_status: confirmed
- cash collected: 22,000
- courier earning: 3,000
- JOVX fee: 2,000
- goods receivable: 17,000
- settlement net: -19,000
- duplicate settlement blocked
- cancellation released claimed job
- draft -> paid blocked
- draft -> approved -> paid passed
- financial ledger mutation blocked

No test order, job, settlement, or financial-ledger row persisted after rollback. Production Hold remained unchanged.
