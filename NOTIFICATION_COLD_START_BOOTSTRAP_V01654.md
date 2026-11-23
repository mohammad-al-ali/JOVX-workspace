# JOVX Member v0.16.54 — Notification Cold Start Bootstrap

## Problem
Android notification taps could carry the correct `action_type` / `action_value` and still visually land on Home when the process was terminated. The app called `runApp()` before Firebase `getInitialMessage()`, so AppShell rendered index 0 before the notification launch destination was known.

## Fix
- Initialize Firebase and capture `getInitialMessage()` before `runApp()`.
- Seed the logical AppShell tab from the notification payload before AppShell is created.
- AppShell now consumes the seeded tab as its initial `index` instead of always starting at Home.
- Pass the pre-captured payload into `JovxNotificationPushService.initialize()` so the initial message is consumed exactly once.
- Nested destinations (product, partner, support, rewards, orders) are pushed after the correct logical tab is already visible.
- Navigation events return immediately after the destination route is pushed, so `destination_opened` represents opening rather than returning from the destination.

## Preserved
- Notification channels, device-token registration, family prize suppression, payload recovery, and v7 push dispatcher behavior remain unchanged.
