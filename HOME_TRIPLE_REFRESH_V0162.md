# JOVX Flutter v0.16.2 — Home Triple Refresh RC

## Scope
Visual-only Home refresh built on the existing JOVX member app logic.

### 1) Market pulse bar
- Added compact weather / USD / gold strip directly below the member header.
- RTL layout, trend arrows, restrained status colors, one unified surface instead of three heavy cards.
- Current values are visual RC placeholders until a live market/weather source is connected.

### 2) Savings + points hero
- Kept one semicircular animated gauge.
- Removed the overlapping side target block that was colliding with the gauge on real phones.
- Target/progress moved into one compact top pill.
- Savings stays the primary number; points and net gain are secondary bottom stats.
- Copy uses "بطاقتك" and "بطاقتك دفعت ثمنها".

### 3) Home spotlight ad V2
- Moved `home_spotlight` directly under the savings hero.
- Preserved AdsRepository, placement, decision, impression, click, partner_view, destination routing, offer sheet and cache behavior.
- Responsive ~16:7 card height, image `BoxFit.cover`, image aligned left to leave a safe text zone on the right.
- Right-to-left dark gradient, small `إعلان` disclosure, `مميز اليوم` chip, dynamic campaign text and CTA overlay.
- Carousel interval changed from 6s to 8s; swipe and pagination retained.

## Not changed
- Supabase / schema / APIs
- points economy
- savings calculations
- ad tracking contracts
- campaign decision logic
