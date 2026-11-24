# JOVX Daily Rewards V2 — Member v0.16.67

## What changed
- Removed the startup-forced DailyRewardGate from the member app.
- Daily reward availability now comes from `member-home-bootstrap` together with the member snapshot.
- Added a Home card: "هديتك اليومية جاهزة" / "كمّل هديتك اليومية".
- The scratch screen is now user-initiated and can be closed and resumed during the same day.
- Network failures no longer silently consume or hide the daily reward.
- Primary memberships remain the only eligible accounts.

## Backend V2 behavior
- Permanent `default` reward pool, independent from seasonal campaign expiry.
- Seasonal `event` campaigns automatically take precedence while active, then the system falls back to the default pool.
- Unlimited rewards, per-reward daily limits, fallback reward, row locking and retry-safe reservation.
- Old unfinished reservations expire after the Baghdad day changes and finite inventory is returned automatically.
- Points reveal remains idempotent through the existing `DAILY_SCRATCH` ledger external id.

## Default safety seed
- One permanent fallback reward is seeded: `10 نقاط`, unlimited.
- Richer reward economics should be configured from JOVX Admin rather than hard-coded into the member app.

## Verification
- Static Dart delimiter validation passed for every modified Dart file.
- Supabase status returned `eligible=true`, `available=true`, `program_enabled=true` for an active primary membership after the migration.
- Flutter SDK is not installed in the execution container, so a device/Flutter build test is still required before release distribution.
