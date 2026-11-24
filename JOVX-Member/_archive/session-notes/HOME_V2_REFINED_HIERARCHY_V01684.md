# Home V2 Refined Hierarchy — v0.16.84

Built on `JOVX-Flutter-v0.16.83-Home-V2-Integrated-Hero-Official.zip`.

## Changes

- Removed the four duplicated Home quick-action buttons (Partners / Store / Rewards / My Card).
- Kept the bottom navigation as the primary app-level navigation surface.
- Reduced repeated savings numbers in the hero: the top-saving partner no longer repeats its amount, and when monthly savings equals the all-time total the first mini-stat switches to the number of savings operations instead of repeating the same total.
- Reworked Abu Watan from repeating the monthly savings total into a dynamic insight based on the member's top savings category and today's strongest offer.
- Rebuilt “Where did your savings go?” around actual savings categories from transaction data, showing the top three categories, percentage share, amount, and progress bar.
- Improved the best-opportunity card with category context, a single clear CTA, and a branded fallback while partner imagery loads or is unavailable.
- Hid the best-opportunity section when there is no valid offer instead of rendering an empty filler card.
- Reduced excessive bottom padding from 152px to 28px to remove the large empty area above the bottom navigation.
- Unified white-card corner radius to 24px and tightened Abu Watan card dimensions for a cleaner visual rhythm.
- Preserved the four-block Home hierarchy: Savings Hero → Abu Watan → Savings Breakdown → Best Opportunity.

## Data integrity

- Savings-category percentages are derived from real confirmed, non-reversed savings transactions.
- No fabricated category values or comparison percentages are introduced.
- Existing Savings details navigation and partner-details navigation remain intact.
