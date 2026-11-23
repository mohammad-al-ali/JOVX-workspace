# Partner Dynamic Tint — v0.16.58 RC

Scope: Partner Details screen only.

- Extracts a restrained accent color from the partner hero image at runtime.
- Uses a 96 px resized decode for low memory/CPU cost.
- Ignores near-white, near-black, low-saturation, and transparent pixels.
- Normalizes saturation/lightness before use to keep contrast predictable.
- Applies a very light accent tint to the page background gradient.
- Applies partner accent to internal tabs, section icon surfaces, partner-store search/focus, category chips, member-value surface, and branch icon surface.
- Keeps JOVX primary CTAs, gold discount badges, text colors, navigation, data, routing, Supabase, offers, and backend logic unchanged.
- Falls back to the standard JOVX palette if the image is missing or color extraction fails.
- Accent colors are cached by image URL for the app session.
- No new package dependency was added.
