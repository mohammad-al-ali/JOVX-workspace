# JOVX Member v0.16.61 — Hero Scan Entry

- Base: v0.16.60 Onboarding Multilingual Polish Official.
- Rebuilt the entry/login screen as a premium full-screen hero matching the approved direction.
- Added the approved official gold JOVX mark as an app asset.
- Added a dedicated family + membership card hero image asset.
- Primary CTA: `مسح كود البطاقة` → existing `CardActivationScreen` flow (scan, then PIN/account activation logic unchanged).
- Secondary CTA: `الدخول بطرق أخرى` → dedicated second screen.
- Other sign-in screen contains:
  1. phone/member-number + PIN,
  2. family member,
  3. guest,
  4. JOVX courier/representative.
- Removed family/guest/courier shortcuts from the first screen to keep the hero clean.
- Existing PIN recovery and keyboard-safe member login behavior preserved.
- Entry copy remains Arabic / Kurdî / English.
