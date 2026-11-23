# JOVX Flutter v0.16.44 — Card Activation Flow Fix

Base: `JOVX-Flutter-v0.16.43-Card-Activation-Final-Polish-RC`

## Scope
Two targeted fixes after device review:

1. **Login keyboard action**
   - When the Android keyboard is visible, the member login CTA is rendered in a dedicated bottom action area above the keyboard.
   - The duplicate in-card CTA is hidden while the keyboard is open.
   - Existing field scrolling/focus behavior remains in place.
   - No authentication/backend logic changed.

2. **Existing-card flow context**
   - When a scanned card resolves to an existing initialized membership (`_CardStep.pin`), the AppBar title changes from `تفعيل بطاقة JOVX` to `تسجيل الدخول ببطاقة JOVX`.
   - The PIN helper copy now explicitly says the card is known and asks for the membership PIN to complete login.
   - The CTA remains `دخول`.
   - Added explicit network timeout/network error Arabic messages; request behavior and 15s API timeout remain unchanged.

## Version
`0.16.44+1644`
