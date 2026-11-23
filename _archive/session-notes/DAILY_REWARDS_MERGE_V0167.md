# JOVX Daily Scratch merge v0.16.7

Base: JOVX-Flutter-v0.16.6-Home-Deal-Stack-Membership-Time-Official

Merged only the Daily Rewards feature layer from the previous Scratch RC:
- member-daily-rewards endpoint
- daily_rewards domain/data/presentation
- DailyRewardGate around the authenticated AppShell

No Home widgets, Home layout, Deal Stack, Membership Time, identity assets, or Home presentation files were replaced by older versions.
Backend remains the deployed Daily Rewards V1 service already used by Admin v0.12.0.
