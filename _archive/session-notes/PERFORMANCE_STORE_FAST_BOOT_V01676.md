# JOVX v0.16.76 — Store Fast Boot

## Goal
Remove secure-storage and secondary store state from the critical path that makes the product catalog visible.

## Changes
- Split store persistence into a fast non-sensitive snapshot (cart, fulfillment choices, analytics session) and a secure address snapshot.
- Start fast local hydration and catalog hydration in parallel.
- Load the encrypted delivery address in the background instead of blocking catalog rendering.
- Checkout explicitly waits for secure-address hydration before using delivery data.
- Cart, fulfillment-method and address changes update the UI before persistence/network work completes; persistence and quote refresh can run in parallel where safe.
- Added race guards so a very fast catalog cannot let late local hydration overwrite a cart or fulfillment choice the member already changed.
- Added a race guard so a delayed secure-storage response cannot overwrite an address the member already edited or selected.
- Preserved legacy address migration from SharedPreferences to FlutterSecureStorage.
- Preserved catalog SWR, image cache V2, shared network clients, cart persistence, delivery methods, extras, orders and checkout behavior.

## Expected effect
The Store can show cached/network catalog content without waiting for Android Keystore / FlutterSecureStorage. On devices where secure storage is slow, first store entry should become visibly faster and more consistent.

## Validation
Static source checks and archive integrity completed in this environment. A real Flutter/Android build and device test remains required before promoting this RC to Official.
