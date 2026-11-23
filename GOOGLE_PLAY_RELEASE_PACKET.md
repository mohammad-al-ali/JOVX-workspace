# JOVX — Google Play Release Packet

Release candidate: `0.16.70+1670`  
Android application ID: `com.jovx.app`  
Target / compile SDK: `36` / `36`  
Prepared: 2026-08-24

## Store identity

- App name: **JOVX**
- Category recommendation: **Shopping**
- Contains ads: **No** for the current release. JOVX Ads / sponsored placements are not enabled in this release.
- Primary language: Arabic. Entry/onboarding also supports Kurdish and English; the authenticated product is still primarily Arabic.

### Short description (Arabic)

بطاقتك للخصومات والتوفير والمكافآت لدى شركاء JOVX.

### Full description (Arabic)

JOVX يجمع عضويتك ومزاياك في مكان واحد. استخدم بطاقة JOVX لدى الشركاء، تابع مقدار التوفير والنقاط، اكتشف العروض والشركاء القريبين، وراجع عملياتك ومكافآتك بسهولة.

مع JOVX يمكنك:
- تفعيل واستخدام عضوية JOVX بأمان.
- معرفة الخصومات والعروض المتاحة لدى الشركاء.
- متابعة التوفير والنقاط وسجل العمليات.
- إدارة أفراد العائلة المصرح لهم ضمن العضوية الأساسية.
- استخدام متجر JOVX وخيارات الاستلام أو التوصيل عند توفرها.
- استلام إشعارات حالة الطلب والجوائز والتنبيهات المهمة.
- التواصل مع الدعم وإدارة حسابك وطلب حذفه.

بعض الميزات، مثل الشركاء القريبين أو التوصيل، تحتاج إذن الموقع عند استخدامها. وضع مندوب التوصيل يستخدم خدمة موقع أمامية مع إشعار Android دائم فقط أثناء رحلة توصيل نشطة.

## Legal URLs

- Privacy Policy: `https://mxtyrcxofcswcrfcjvaf.supabase.co/functions/v1/jovx-legal?page=privacy`
- Terms: `https://mxtyrcxofcswcrfcjvaf.supabase.co/functions/v1/jovx-legal?page=terms`
- External account deletion: `https://mxtyrcxofcswcrfcjvaf.supabase.co/functions/v1/jovx-legal?page=delete`

The deletion page supports both primary and family accounts and uses a dedicated rate-limited verification endpoint. Account deletion completion is restricted to Super Admin, performs personal-data cleanup/anonymization, removes Auth access, and retains only narrowly-scoped business/security records after de-identification where needed.

## Data Safety working sheet

This is the implementation-based answer sheet to use when completing Play Console. Re-check the final AAB and any SDK changes before submission.

| Data type | Collected | Shared | Purpose / notes |
|---|---|---|---|
| Name | Yes | Service providers only | Account management, membership, delivery/support |
| Phone number | Yes | Service providers only | Authentication, account, delivery/support |
| User/account IDs | Yes | Service providers only | Membership, security, synchronization |
| Profile photo | Optional | Service providers only | Optional account profile |
| Precise location | Conditional | Service providers only | Nearby/map/delivery; courier active-trip tracking |
| Approximate location | Conditional | Service providers only | Nearby/location functionality |
| Purchase/order history | Yes | Service providers / involved fulfillment partner as required | Store orders and fulfillment |
| Savings/points/discount activity | Yes | Service providers only | Membership benefits and accounting |
| Support messages | Conditional | Service providers only | Customer support |
| App interactions / security events | Yes | Service providers only | Functionality, fraud prevention, reliability |
| Device / push token | Conditional | Firebase/service providers | Push notifications |
| Crash/analytics SDK data | No dedicated Analytics/Crashlytics SDK in this release | — | Re-evaluate if added later |
| Contacts | No | No | Not requested |
| Health data | No | No | Not used |

“Service providers only” should be evaluated against Google Play's service-provider exception when filling the final **Shared** answers. JOVX does not sell user data.

## Permissions declaration

### Camera

Use: QR/card/transaction scanning. Camera hardware is declared `required=false`.

### Notifications

Use: order status, rewards, security and service notifications.

### Location

Manifest intentionally contains:
- `ACCESS_COARSE_LOCATION`
- `ACCESS_FINE_LOCATION`
- `FOREGROUND_SERVICE`
- `FOREGROUND_SERVICE_LOCATION`

Manifest intentionally does **not** contain `ACCESS_BACKGROUND_LOCATION`.

The courier disclosure is shown before requesting location permission. Tracking starts only when the courier is online **and** has an active delivery job, uses an ongoing Android foreground-service notification, and stops when the job ends or the courier goes offline.

### Foreground Service — Play Console declaration text

**Type:** Location

**Functionality:** JOVX Delivery allows an authenticated courier to share live precise location only while an assigned delivery trip is active. Location updates are required for active-trip routing and delivery operations. The user explicitly turns courier availability on and sees an ongoing Android notification while the tracking service is active.

**If deferred:** route and dispatch location becomes stale, which can delay active-delivery navigation/operations.

**If interrupted:** live trip location stops updating until the courier returns to the active trip and tracking resumes; order-status actions remain available.

**Suggested demo video sequence:**
1. Sign in with a courier test account.
2. Show an assigned active delivery.
3. Turn courier online / start the active delivery flow.
4. Show the JOVX prominent location disclosure.
5. Accept and show Android's runtime location permission prompt.
6. Show the persistent `JOVX Delivery نشط` Android notification.
7. Switch briefly to another app and show that the persistent notification remains during the trip.
8. End the trip or go offline and show that tracking/ongoing notification stops.

## App access for Google review

Because important functionality is account restricted, prepare non-production reviewer credentials immediately before submission:
- Primary Member test account with active membership.
- Family Member test account if Play review needs that flow.
- Courier test account only if foreground-service review requires access.

Never put production/admin credentials in Play Console review instructions.

## Content / declarations

- Financial services: **No** — points/savings are loyalty benefits, not banking/investment services.
- Gambling: **No** — rewards/scratch are membership promotional rewards, not paid wagering. Keep reward mechanics free of purchase-to-enter gambling characteristics.
- User-generated public content: **No** in the current release.
- Ads: **No** in the current release. Update the declaration before enabling sponsored JOVX Ads placements.

## Required Play assets not generatable from source alone

Create from the final Release build/device, not from mockups:
- Phone screenshots of Home, Partners, Partner details, Savings/Points, Store/Orders, Rewards.
- Foreground-service declaration video for courier flow.
- Feature graphic if required by the chosen listing configuration.

Screenshots must match the final build and real UI state.
