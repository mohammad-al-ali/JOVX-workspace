# JOVX Admin Daily Rewards V2 — v0.12.2

## Admin controls
- Global Daily Rewards program ON/OFF switch.
- Persistent Default Pool shown separately from seasonal campaigns.
- Daily metrics: claims, revealed, reserved, active seasonal campaigns.
- Health checks for default pool and fallback reward.
- Seasonal campaigns with priority.
- Reward create/edit controls for:
  - reward type and points value
  - probability weight
  - finite or unlimited inventory
  - optional daily limit
  - rarity and description
  - protected fallback reward
- Default campaign activation is controlled only by the program switch.

## Reliability
- A seasonal campaign ending no longer turns Daily Rewards off.
- A permanent fallback points reward protects the system from an empty reward pool.
- Stale reserved prizes are released automatically by the backend maintenance job after the Baghdad day changes.

## Verification
- Static Dart delimiter validation passed for every modified Dart file.
- Backend V2 Edge Functions and database migrations are already deployed.
- Flutter SDK is not installed in the execution container, so build/device testing is still required.
