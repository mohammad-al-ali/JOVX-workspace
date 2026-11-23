# Admin rebuild — phase 1: Home

Owner requested five separate phases with an explicit pause after each. This change completes Home only. Do not start membership, store management, rewards, or records redesign until the owner confirms the next phase. The final Android Studio source ZIP is requested after all five phases.

## Delivered

- Home contains inline Grocery, Points Store, and Customer Support queues, restricted by existing capabilities.
- Queue status chips operate locally; older unresolved work remains visible. Completed records retain Saturday–Friday grouping in Syria time.
- Original `assets/branding/app_icon.png`, theme tokens, fonts and app icons are unchanged. Original logo and JOVX are centered in the shell toolbar; account and sync are physically on the left.
- Account sheet shows the authenticated role and identifier; logout requires confirmation. Home sync refreshes the visible queue.
- Each queue loads independently through the existing compact endpoints. Polling every 15 seconds only occurs when Home is active, foregrounded and uncovered. Historical views stay stable while reading. Duplicate requests coalesce, stale snapshots remain visible with a warning, and mutation refreshes wait for older reads before fetching again.
- Grocery cards expose recipient, item quantities, address, notes and estimated/final total while preserving existing WhatsApp, cancellation, actual-weight and payment-confirmation behavior.
- Store orders reuse existing fulfillment and handoff-code actions. Support opens existing ticket/reply functionality. Store pagination remains available.
- Old Home shortcut/summary widgets and their obsolete tests were replaced. Other main tabs retain their current content/navigation until their respective phases; final five-tab split is not yet applied.

## Validation

- Full Flutter suite: 122 permanent tests plus one temporary visual QA test passed.
- Strict Flutter analysis: no issues.
- Final focused rerun: 8 Home tests plus visual QA passed.
- Rendered real Flutter UI at 390×900 and 320×850 with text scale 1.6; inspected branding, RTL toolbar, cards and scrolling. Preview uses synthetic orders.
- No backend deployment, Member changes, release, APK or cloud build. Existing data endpoint limits are unchanged. This phase does not change the commercial/financial lifecycle or move actual-weight confirmation earlier.

## Remaining phases (require owner confirmation)

2. إدارة العضوية
3. إدارة المتجر
4. المكافآت
5. السجلات and final five-tab integration, then final Android Studio ZIP and device testing.
