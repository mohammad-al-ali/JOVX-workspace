# Staff banners — Admin 0.12.64+185

The approved personalized banners are now implemented in the Admin Home screen. This release does not modify the Member application.

- DH1: Grocery; MN2: Points Store; SH3: General Store and Partners; SC4: Membership and Customer Service.
- Exactly one banner follows the authenticated staff focus already supplied by the server. Selecting a different queue does not change the responsible person's banner. No assigned focus means no staff banner.
- Illustrations use the approved local design sheet, displayed through bounded viewports. Arabic headings and descriptions are native IBM text with system text scaling, not text baked into an image. The green identity and restrained gold border are retained.
- Existing quick actions and scoped store destinations remain below the banner. All capabilities remain unchanged.
- Home's header scrolls with the order area, avoiding overflow when larger text increases the banner and action height.
- No new network request, backend deployment, credential, membership or data mutation is introduced.

Validation: all 177 permanent Flutter tests passed; analyzer reports no issues. One temporary visual test rendered all four banners at 390px and 320px with 1.6 text scaling. Verified each account sees its own name and that unassigned accounts see no banner. Reviewed the rendered illustrations and RTL layout. The temporary screenshot harness is excluded from the deliverable.

The ZIP includes the full Android Studio source and the bundled illustration asset. No APK was built or installed in this environment.
