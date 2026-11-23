# JOVX Member v0.17.11 — Rewards Build Fix RC

Target: `0.17.11+1711`

## Trigger

Android debug build on SM S908E failed in `lib/features/rewards/presentation/my_rewards_screen.dart` because `ListView` was invoked inside a `const` expression.

## Root cause

The loading branch used `const ListView(...)`. `ListView` does not expose a const constructor, even though the contained skeleton widgets are const-capable.

## Fix

Removed `const` from the `ListView` constructor only. No rewards behavior, data source, loading state, navigation, Firebase, backend contract, or visual design was changed.

## Validation status

Static source audit performed in the packaging environment. Flutter/Android build must be rerun on the Windows Flutter environment because Flutter is unavailable in the packaging environment.
