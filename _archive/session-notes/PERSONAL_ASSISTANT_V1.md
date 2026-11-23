# JOVX Personal Assistant V1 — Member

Version: `0.16.90+1690`

## Implemented
- The second onboarding page is now **Choose your JOVX companion**.
- Companion choice is mandatory before onboarding can finish; Skip routes the user to the companion page until a choice is made.
- Official Nasef and Abu Watan portraits are bundled under `assets/personal_assistant/`.
- The first choice is persisted locally and synced to the signed-in member account on the first assistant resolution.
- The Home assistant card is persona-aware and contains no chat field or user text input.
- The Home card resolves messages from the deployed `member-personal-assistant` Edge Function without blocking initial Home paint.
- Manual Admin campaigns have precedence over automatic content.
- Automatic content chooses a safe topic from member facts/rules and, when enabled, uses controlled AI only to phrase the message.
- Local fallback copy is persona-aware if the assistant endpoint or AI is temporarily unavailable.
- Supported destinations: partners, a specific partner, store, points, rewards, savings, membership and profile.
- Impressions and clicks are tracked server-side.
- Assistant content refreshes on Home refresh and when the app returns to the foreground.
- The member can change the companion later from Profile → **شريكك في JOVX**.

## Backend live contract
Production schema tables:
- `assistant_personas`
- `assistant_member_preferences`
- `assistant_campaigns`
- `assistant_events`
- `assistant_ai_cache`

Deployed functions:
- `member-personal-assistant` — member JWT required.
- `admin-personal-assistant` — Admin JWT required.
- `service_assistant_campaign_metrics(uuid[])` — service-role-only aggregate RPC used by Admin metrics.

All assistant tables use RLS with no direct client policies; access is intentionally mediated by authenticated Edge Functions. Supporting foreign-key and campaign/event indexes are installed in production.
