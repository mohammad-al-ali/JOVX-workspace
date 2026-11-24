# Admin UI identity colors — 2026-10-04

The Admin UI now uses the Member Visual Identity V3 palette from
`apps/member/lib/core/design/jovx_colors.dart` and its shared theme/header roles.

- Evergreen `#0F3D32`: primary buttons, headings and readable green text.
- Emerald `#16C47F`: active controls, navigation icons and progress indicators.
- Mint `#C9F1E6` and mint soft `#EAF8F3`: supporting surfaces.
- Warm accent `#E4A93A` and warm soft `#F8EED8`: highlighted actions.
- Soft white `#FAF7F0`, white `#FFFFFF`, ink `#0D1110`, gray `#6B7470`:
  backgrounds and text.
- Shared success, warning, error and information colors replace legacy colors.

The app theme covers buttons, navigation, tabs, chips, fields, selection controls,
dialogs, sheets, menus and text selection. Screen-specific colors now use the
central palette, including partner previews, points, ads and grocery management.
Media crop/camera masks keep neutral colors for image visibility.

Launcher artwork, Member source, app version and backend behavior are unchanged.
The previous general-delivery removal and grocery WhatsApp delivery are preserved.

Validation: 106 tests passed; strict Flutter analysis passed. RTL phone-width
widget renders checked dashboard, login, partner preview and themed controls.
The final contrast adjustments passed targeted tests. No APK build was run.
