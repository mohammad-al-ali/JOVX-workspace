# JOVX Member v0.16.52 — External Push Payload Recovery

- Keeps the v0.16.50 notification deep-link router and v0.16.51 Android external-tap compatibility.
- Removes the unsafe fallback that treated a missing notification destination as Home.
- When an external notification tap arrives without `action_type`, the app recovers the destination from the member notification inbox using `notification_id`, with `campaign_id` as a secondary lookup.
- Recovered fields include `action_type`, `action_value`, `kind`, `category`, and support `ticket_id`.
- If the destination cannot be recovered, the app opens without forcing a Home navigation.
- `destination_opened` remains recorded only after a successful destination navigation.
