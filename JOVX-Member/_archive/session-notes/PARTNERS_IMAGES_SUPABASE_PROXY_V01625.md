# JOVX v0.16.25 — Partner Images Supabase Proxy

- Added authenticated JOVX image headers for partner cover requests served through the Supabase Edge Function `jovx-partner-cover`.
- Partner cards, partner details, Home smart deals, premium Home offers, and Offers now pass the required public anon authorization headers when the URL is the JOVX partner-cover endpoint.
- Backend `partners.image_url` values for all 11 active partners were normalized to the Supabase partner-cover endpoint.
- The partner-cover endpoint maps each active partner to a deterministic category-appropriate source and serves the bytes from the Supabase domain with caching.
- Existing UI fallback remains intact if a cover request fails.
- No partner discounts, offers, membership logic, points logic, or navigation behavior changed.
