# Admin rebuild — phase 4: Rewards

The owner authorized المكافآت after Store management. This phase is complete; pause before Records until the owner confirms. The final Android Studio source ZIP remains due after all five phases.

## Delivered

- Added the independent Rewards root with four capability-filtered sections: شاهد واربح, النقاط, امسح واربح and السحوبات. Only visited sections fetch data, visited sections retain their local drafts, and toolbar sync targets the visible section. Normal advertising campaigns and notifications remain available through the optional tools menu and existing permissions.
- The administrator now sees the five agreed main destinations: الرئيسية, إدارة العضوية, إدارة المتجر, المكافآت and السجلات. Records currently contains the existing oversight tools; its redesign remains phase 5. It no longer preloads reward-program endpoints. Restricted roles only see authorized destinations.
- Rewarded videos open directly with creation, Arabic-normalized search, status chips and weekly campaign cards. Statistics and runtime controls are expandable. Unpaid campaigns cannot be activated, billing permissions remain enforced, and ending a campaign requires confirmation. Failed reads offer retry instead of a false empty-success state.
- Points shows balances and the existing earning/redemption rates, followed by general settings with their own save action. Purchase rules, funding, totals and sensitive earning/redemption controls are expandable. Super-admin checks, server gates and explicit rollout confirmation remain in force. Sync preserves edits, and saving one settings group preserves the other group's draft.
- Daily rewards uses direct sections for daily prizes, campaigns and history. Pending reward changes remain drafts across section navigation and sync; the responsive approval bar preserves the existing preview/publish flow. Existing fallback, odds, inventory and campaign behavior is unchanged.
- Draws opens the list with clear create/add-prize actions; lengthy editors are shown on request. New-draw prize drafts survive failed creation, duplicate submissions are blocked, and winner counts must be whole numbers from 1 to 1000. Arabic and Persian digits are accepted for counts and daily points. Existing fairness, draw-room, assignment and claim algorithms are unchanged.
- Original logo asset, palette and fonts are unchanged. Toolbar account/sync stay on the physical left, and long bottom destination names use two lines. Existing Saturday–Friday weekly grouping is retained.

## Validation

- Full Flutter run: 151 tests passed (150 permanent tests plus one temporary visual QA test).
- Twelve phase 4 tests cover numeric validation, root routing, lazy reads and targeted sync, draft preservation, role restrictions, records/program separation, retry states, general versus sensitive point saves, rollout confirmation, duplicate draw creation, payment/end-campaign gates, and disposal during a pending response.
- Strict Flutter analysis: no issues. Git whitespace check passed.
- Rendered actual Flutter RTL screens at 390×900 and 320×850 with 1.6 text scale, including four sections and the draw editor; no rendering exceptions. Preview uses synthetic data.
- No backend deployment, live reward/points mutations, notification sends, Member edits, release, cloud build, APK/device test or final ZIP in this phase. Endpoint payload limits are unchanged; no measured speed improvement is claimed.

## Remaining

5. السجلات: redesign and final integration after owner confirmation, followed by the complete Android Studio source ZIP and device testing.
