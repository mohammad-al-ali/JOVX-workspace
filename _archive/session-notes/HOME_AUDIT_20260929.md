# Home audit follow-up

Base: 75a54d796ad940ed20d3412fad461c5ec76ef5f6.

## Executed checks
- Live daily reward transactional test: reserve/reveal succeeded, exactly 100 internal units (10 public points), repeat reveal does not double-credit, repeat reserve uses same claim. Test writes rolled back.
- Weekly grocery query-builder test passed: Syria week boundaries, owner filter, pagination, invalid offsets, old-client compatibility.
- Inspected deployed member-experience: favorites are persisted per authenticated user, including owner-scoped removal and reload.

## Bugs fixed from source review
- Late experience/favorite and savings responses could overwrite state after account change. Bind writes to member epoch, identity and session generation; discard stale results.
- New login clears experience state and detached requests. Old favorite loads cannot overwrite a more recent saved favorite. Concurrent favorite writes are suppressed while saving.
- Notifications now clear and reload on account change; load/navigation/read/preferences results require the same account generation. Preference save cannot restore an old account's list.
- Experience, savings and notification reads have a 15-second timeout; failed refreshes preserve valid same-account data.

## Verification limits
Flutter/Dart are not installed in this workspace. Added home_account_isolation_test.dart for account-boundary, favorite read/write race and disposed-controller responses, but did NOT execute these Flutter tests. No Android build, touch/scratch gesture, real notification delivery or offline-device test was performed. Member reward backend passed; this does not prove device UI correctness. Added owner-checked single-order RPC and a screen fallback to open historical notification targets outside the displayed week. Device navigation remains unverified.
