# JOVX Member v0.17.2 — Final E2E Ledger Fix RC

## Why this release exists
Final Backend E2E found a release blocker in the Dukan Al Hara grocery path: member pricing and savings were calculated on the grocery order, but successful OTP delivery did not realize grocery savings into `savings_ledger` and did not award Store-purchase points into `points_ledger`. As a result, the unified JOVX savings/points wallet could diverge from a delivered grocery order.

## Fix
- Live migration `grocery_delivery_rewards_ledger_v1` updates grocery finalization only.
- Successful delivered grocery orders now post idempotent `STORE_PURCHASE` points using the existing `points_syp_per_point` setting and the existing points gates/caps.
- Realized positive grocery savings now post idempotently to the unified savings ledger as `store_purchase`.
- `member-savings` is live at v6 and includes delivered Dukan Al Hara orders in Store history/summary while preserving the existing client response contract.
- No product feature was added and the grocery store remains on Production Hold.

## Backend E2E result
Transactional rollback test passed:
- order/job: delivered
- fee: 5,000 SYP
- courier earning: 3,000 SYP
- JOVX share: 2,000 SYP
- item stock: 30 -> 29 inside the transaction, restored to 30 after rollback
- realized savings: 1,000 SYP
- points: 17 at 1 point / 1,000 SYP on 17,000 SYP goods subtotal
- member balance deltas: +1,000 SYP savings / +17 points inside transaction
- OTP: verified, zero failed attempts
- push queues: Admin +1, Member +8, Courier +1
- courier: returned to `available` after finalize
- rollback: no test order/job/ledger rows persisted

## Device/build boundary
Flutter/Dart SDK was not available in the execution environment. No claim is made that an Android APK was built or that physical-device FCM/UI flow was executed for this release.
