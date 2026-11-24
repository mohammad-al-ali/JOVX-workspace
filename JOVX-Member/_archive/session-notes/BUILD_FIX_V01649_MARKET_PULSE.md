# v0.16.49 New SYP Currency Migration — Build Fix

Fixes Dart compile error in `market_pulse_repository.dart` by restoring the missing endpoint constant:

`JovxEndpoints.marketPulse = 'market-pulse'`

No backend, currency conversion, family wallet, rewards, or notification logic changed in this build-fix package.
