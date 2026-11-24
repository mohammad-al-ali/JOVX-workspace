# JOVX Account / Profile Final Polish — v0.16.32

This release candidate polishes the member Account screen on top of v0.16.31 Official.

## Copy & hierarchy
- `أيامك` is now `يوم متبقٍ` to match the digital card.
- `حذف` is now `حذف الصورة`; the existing confirmation dialog remains unchanged.
- Membership value rows no longer repeat the savings and points totals already shown in the hero summary.
- `تفاصيل الحساب` is now `بياناتي الشخصية`.
- Recovery-code copy is Arabic-first: `رمز PIN ورمز الاسترداد`.
- `الخصوصية والحساب` is now `الخصوصية وحذف الحساب`.
- Help copy is simplified.

## Production polish
- The App Diagnostics entry is hidden by default from the normal profile UI.
- Diagnostics can still be exposed for support/development builds with `--dart-define=JOVX_DIAGNOSTICS=true`.
- Chevron colors are normalized to the JOVX emerald accent.

## Scope
- No backend, authentication, family, avatar, savings, points, rewards, orders, or logout logic was changed.
