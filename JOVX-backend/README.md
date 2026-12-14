# JOVX Backend

باكند JOVX: Java 21 وSpring Boot وSpring Modulith وSpring Security JWT وPostgreSQL. هذا المستودع يحتوي الباكند واختباراته وترحيلات مخططه فقط.

المستودع: https://github.com/mohammad-al-ali/JOVX-workspace (هذا المشروع في مجلد `JOVX-backend`). النشر والترحيلات: `../docs/deploy.md`.

## البنية

- `src/main/java/com/jovx/api/security`: المستخدمون وPIN والدخول والجلسات والأدوار والصلاحيات.
- `src/main/java/com/jovx/api/partners`: الشركاء والمنشآت والفروع وموظفو الشركاء وقوائم التسجيل، بتنظيم controller/service/repository/model/dto/config.
- `src/main/java/com/jovx/api/releases`: إصدارات التطبيقات وسياسة التحديث من داخل التطبيق.
- `src/main/resources/db/postgresql`: ترحيلات Flyway V1 إلى V8؛ لا تُعدّل ترحيلًا سبق تطبيقه. V8 تستبدل المنشآت والفروع بالمتاجر، وتعيد تسمية صلاحية الإدارة إلى `partner.store.manage`.
- `src/test`: اختبارات السلوك والتكامل وحدود الوحدات.

[شرح البنية وتدفق إنشاء الشريك](docs/backend-structure-ar.md).

## التشغيل

افتح `pom.xml` في IntelliJ باستخدام Java 21، ثم شغّل `com.jovx.api.JovxApiApplication`. أضف متغيرات قاعدة التطوير المخصصة للباكند:

```text
DB_URL=jdbc:postgresql://<host>:<port>/<database>
DB_USERNAME=<database-user>
DB_PASSWORD=<database-password>
```

اختياري: `DB_POOL_SIZE` لحجم مجمّع الاتصالات (الافتراضي 4، مناسب لحدود Supabase المجانية).

لا تحفظ القيم السرية في Git. الإعداد الافتراضي `local-postgres` يدعم عنوان PostgreSQL محليًا أو سحابيًا.

### التشغيل المحلي بملف .env

بدل ضبط المتغيرات في IntelliJ، أنشئ ملف `.env` بجانب `pom.xml` (يتجاهله Git) ثم شغّل `.\run-local.ps1`. السكربت يحمّل القيم لهذه العملية فقط ولا يطبّق الترحيلات.

```text
DB_URL=jdbc:postgresql://<host>:<port>/<database>?sslmode=require
DB_USERNAME=<database-user>
DB_PASSWORD=<database-password>
DB_POOL_SIZE=4
NOTIFICATIONS_DISPATCH_ENABLED=false
LOW_BALANCE_ALERTS_ENABLED=false
MEMBERSHIP_REMINDERS_ENABLED=false
```

الأسطر الثلاثة الأخيرة مهمة عند الاتصال بقاعدة مستضافة مشتركة مع الخادم المنشور: تمنع جهازك من إرسال الإشعارات والتذكيرات مرة ثانية. اختياري: `OPENAPI_ENABLED=true`، و`SERVER_ADDRESS=0.0.0.0` ليصل هاتف أو محاكي إلى الخادم.

**مفاتيح توقيع الدخول (JWT):** الخادم يوقّع توكن الدخول بمفتاح خاص `private.pem` ويتحقق منه بمفتاح عام `public.pem`. الملفان لا يُرفعان إلى Git. افتراضيًا يُقرآن من مجلد `.local/identity-keys` في جهاز التطوير الأصلي؛ في أي جهاز أو خادم آخر أنشئ زوجًا جديدًا وحدّد مكانه بالمتغيرين `JWT_PUBLIC_KEY_LOCATION` و`JWT_PRIVATE_KEY_LOCATION`:

```bash
openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out private.pem
openssl pkey -in private.pem -pubout -out public.pem
```

تغيير المفاتيح يُبطل التوكنات الصادرة سابقًا فقط؛ يكفي أن يسجّل المستخدمون الدخول مجددًا.

## النشر على Render (Docker)

1. أنشئ Web Service من هذا المستودع، الفرع `main`، بنوع **Docker** واضبط **Root Directory** على `JOVX-backend` (يُستخدم `Dockerfile` الموجود فيه؛ البناء بصورة Maven الرسمية دون تنزيل wrapper).
2. في **Secret Files** أضف `public.pem` و`private.pem` (زوج خاص بـRender، لا تعيد استخدام مفاتيح جهازك).
3. في **Environment** أضف:

```text
DB_URL=jdbc:postgresql://<supabase-session-pooler-host>:5432/postgres?sslmode=require
DB_USERNAME=<database-user>
DB_PASSWORD=<database-password>
JWT_PUBLIC_KEY_LOCATION=file:/etc/secrets/public.pem
JWT_PRIVATE_KEY_LOCATION=file:/etc/secrets/private.pem
```

4. اضبط **Health Check Path** على `/actuator/health`.

الحاوية تستمع على `0.0.0.0` وعلى المنفذ الذي يحدده Render عبر `PORT`. الترحيلات لا تعمل تلقائيًا عند التشغيل؛ طبّقها على القاعدة قبل نشر إصدار يحتاجها. بناء الصورة لا يشغّل الاختبارات؛ شغّل `verify` محليًا قبل الدفع. اختياريًا: `JWT_ISSUER` لتغيير جهة الإصدار.

**منع السكون (keep-alive):** يرسل الخادم لنفسه `GET {url}/actuator/health` كل فترة حتى لا توقفه الخطة المجانية بعد 15 دقيقة دون طلبات. لا يحتاج إعدادًا على Render:

- `KEEP_ALIVE_URL`: العنوان العام للخدمة؛ الافتراضي هو `RENDER_EXTERNAL_URL` الذي يضيفه Render تلقائيًا. إن كان فارغًا (التطوير المحلي والاختبارات) فالميزة متوقفة.
- `KEEP_ALIVE_INTERVAL`: الفترة بين الطلبات، الافتراضي `13m`. يجب كتابة الوحدة (`13m` وليس `13`).
- `KEEP_ALIVE_ENABLED`: الافتراضي `true`؛ القيمة `false` توقف الميزة.
- `KEEP_ALIVE_ZONE` / `KEEP_ALIVE_FROM` / `KEEP_ALIVE_UNTIL`: ساعات العمل اليومية للميزة، الافتراضي `Asia/Damascus` من `07:00` إلى `01:00` (تعبر منتصف الليل). خارجها لا يُرسل الطلب فيُطفئه Render بعد 15 دقيقة، وأول طلب بعد `07:00` يوقظه من جديد.

على قاعدة جديدة مخصصة لهذا الباكند، شغّل ترحيلات Flyway قبل التشغيل. يستخدم Maven plugin متغيرات منفصلة بصلاحيات الترحيل:

```text
JOVX_MIGRATION_URL
JOVX_MIGRATION_USER
JOVX_MIGRATION_PASSWORD
```

ثم نفّذ `./mvnw flyway:migrate`، أو `./mvnw.cmd flyway:migrate` في Windows. لا تُشغّل ذلك على قاعدة الإنتاج الأصلية. حساب Super Admin وبيانات الاختبار والمفاتيح لا تُنشأ تلقائيًا عند التشغيل ولا تُنشر هنا.

المنفذ الافتراضي `18080` على loopback، وفحص التشغيل: `http://127.0.0.1:18080/actuator/health`. استجابة health لا تغني عن اختبار الدخول واتصال قاعدة البيانات.

## واجهات الشريك بعد التسجيل

| العملية | المسار | من يملكها |
|---|---|---|
| قائمة الشركاء (صفحات: `limit` افتراضيًا 20 وحدها الأقصى 100، و`offset`، والبحث `q` بالاسم أو الهاتف أو اسم المتجر) وتفاصيل شريك | `GET /api/v1/admin/partners`، `GET /api/v1/admin/partners/{id}` | Super Admin أو Admin بـ`partner.create` أو `partner.branch.manage` |
| الحد الأدنى للخصم | `PUT /api/v1/admin/partners/{id}/discount` | Super Admin أو `partner.create` فقط |
| متاجر الشريك (إدارة): إضافة، تعديل، إيقاف/إعادة تفعيل، مواعيد العمل | `POST .../{id}/stores`، `PUT .../{id}/stores/{sid}`، `PUT .../{id}/stores/{sid}/status`، `PUT .../{id}/stores/{sid}/hours` | Super Admin أو `partner.store.manage` |
| ملف الشريك ومتاجره | `GET /api/v1/partner/profile`، `POST /api/v1/partner/stores`، `PUT /api/v1/partner/stores/{sid}`، `PUT /api/v1/partner/stores/{sid}/status`، `PUT /api/v1/partner/stores/{sid}/hours` | الشريك المالك |
| الموظفون | `GET /api/v1/partner/employees`، `PUT .../employees/{id}/status`، `PUT .../employees/{id}/pin`، `PUT .../employees/{id}/stores` | الشريك المالك (`employee.suspend`/`reactivate`/`pin.change`/`create`) |
| تغيير PIN الشريك | `PUT /api/v1/account/pin` (`currentPin`, `newPin`) | الشريك فقط؛ ينهي كل جلساته |
| الموقع الافتراضي (قراءة) | `GET /api/v1/public/location-defaults` (204 إن لم يُحدد)، ويُضاف أيضًا كحقل `defaults` إلى `GET /api/v1/reference-data` | عام |
| تغيير الموقع الافتراضي | `PUT /api/v1/admin/reference-defaults` (`cityId`, `addressId`؛ الحي يجب أن يتبع المدينة) | Super Admin أو `partner.create` |
| دليل المتاجر العام حسب المدينة | `GET /api/v1/public/partners?cityId=` (اختياري؛ المتاجر النشطة لشركاء نشطين في المدينة، مع الموقع والمواعيد) | عام |

يُسمح بإيقاف أي متجر؛ الموظف المكلف بمتاجر موقوفة فقط لا يستطيع الدخول، والشريك النشط يدخل ولو أُوقفت كل متاجره. المواعيد بتوقيت دمشق، والإغلاق قبل الفتح يعني بعد منتصف الليل. إيقاف الموظف أو تغيير PIN له ينهي جلساته، وإعادة التفعيل تتطلب دخولًا جديدًا. متجر يضاف لشريك معلق يبقى معلقًا ويُفعّل معه. هاتف التواصل مستقل عن هاتف الدخول. إعادة ضبط PIN الشريك من الإدارة مؤجلة.

## إصدارات التطبيقات والتحديث من داخل التطبيق

البناء التلقائي (CI) ينشر لكل تطبيق ملف `version.json` على العنوان `{RELEASES_MANIFEST_BASE_URL}/{admin|member}/android/version.json`، ومعه ملف APK تحت `RELEASES_DOWNLOAD_URL_PREFIX`. الخادم لا يقرأ إلا هذا المصدر المحدد في الإعدادات، ويرفض أي رابط تنزيل خارج البادئة المحددة.

| العملية | المسار | من يملكها |
|---|---|---|
| فحص التحديث (عام) | `GET /api/v1/app-updates?app=member&platform=android&build=123` | أي تطبيق، دون دخول |
| الإصدارات والحد الأدنى | `GET /api/v1/admin/app-releases/{app}` | Super Admin أو `app.release.manage` |
| آخر بناء من version.json | `GET /api/v1/admin/app-releases/{app}/manifest` | نفس الصلاحية |
| استيراده كمسودة | `POST /api/v1/admin/app-releases/{app}/import` | نفس الصلاحية |
| السياسة (اختياري، إجباري، أو اختياري حتى تاريخ) | `PUT /api/v1/admin/app-releases/releases/{id}/policy` | نفس الصلاحية |
| نشر أو إيقاف إصدار | `POST .../releases/{id}/publish`، `POST .../releases/{id}/withdraw` | نفس الصلاحية |
| أقل إصدار مدعوم | `PUT /api/v1/admin/app-releases/{app}/min-supported` | نفس الصلاحية |

الجواب `NONE` أو `OPTIONAL` أو `REQUIRED`، ومعه الرابط وبصمة SHA-256. يصبح التحديث إجباريًا في ثلاث حالات: إذا كان الإصدار أقل من الحد الأدنى المدعوم، أو كان أي إصدار أحدث منشور بوضع إجباري، أو انقضى الموعد النهائي لتحديث اختياري. المسودات والإصدارات الموقوفة لا تُعرض على التطبيقات. وتطبيق V4 لازم قبل نشر هذا الإصدار من الخادم.

## العضوية والنقاط (V5)

| العملية | المسار | من يملكها |
|---|---|---|
| خطط العضوية | `GET/POST /api/v1/admin/membership-plans`، `PUT .../{id}` | Super Admin أو `member.manage` |
| مخزون البطاقات المطبوعة | `GET /api/v1/admin/member-cards`، `POST /api/v1/admin/member-cards/batches` | نفس الصلاحية |
| بيع العضوية (إنشاء العضو وربط البطاقة وتسجيل الدفع) | `POST /api/v1/admin/members` | نفس الصلاحية |
| البحث والتفاصيل | `GET /api/v1/admin/members?q=`، `GET .../{id}` | نفس الصلاحية |
| التجديد | `POST /api/v1/admin/members/{id}/renewals` | نفس الصلاحية |
| إيقاف البطاقة (دون استبدال) | `POST /api/v1/admin/members/{id}/card/suspension` | نفس الصلاحية |
| إعادة تعيين PIN العضو | `PUT /api/v1/admin/members/{id}/pin` | نفس الصلاحية |
| الحسابات العائلية للعضو (عرض الحالية، وإزالة حساب مع سبب اختياري يُحفظ في سجل التدقيق ويُشعَر صاحب البطاقة) | `GET /api/v1/admin/members/{id}/family-accounts`، `POST .../family-accounts/{accountId}/removal` | نفس الصلاحية |
| إنشاء الحساب بالبطاقة (أول PIN) | `POST /api/v1/member/claim` | عام، بحدود المحاولات نفسها للدخول |
| حالة البطاقة بعد مسحها، قبل أي PIN: `NEW` أو `ACTIVATED` أو `SUSPENDED` أو `UNKNOWN` (لا اسم ولا هاتف) | `POST /api/v1/member/card-state` | عام، بحدود المحاولات نفسها للدخول (حاوية خاصة بها لكل IP) |
| الدخول بالبطاقة والـ PIN، والجواب هو جواب `/auth/login` نفسه (البطاقة الموقوفة `409 CARD_SUSPENDED` دون فحص PIN، والخطأ يُحتسب على عدّاد القفل نفسه كالدخول بالهاتف) | `POST /api/v1/member/card-login` | عام، بحدود المحاولات نفسها للدخول (حاوية خاصة بها لكل IP) |
| بيانات العضو وبطاقته | `GET /api/v1/member/me` | العضو |
| تعديل تاريخ الميلاد أو مسحه (V18) | `PUT /api/v1/member/birth-date` | العضو |
| رفع صورة العضو أو استبدالها (V19) | `PUT /api/v1/member/avatar` (جزء `file` في multipart) | العضو |
| حذف صورة العضو (تكراره آمن) | `DELETE /api/v1/member/avatar` | العضو |
| رمز QR لمدة 60 ثانية | `POST /api/v1/member/scan-token` | العضو، بعضوية سارية وبطاقة نشطة |
| تسجيل الهاتف لرمز البطاقة دون اتصال (V30، يحتاج `OFFLINE_CODE_SECRET_KEY`) | `PUT /api/v1/member/offline-code/device` | العضو أو الحساب العائلي، 10 مرات في 24 ساعة |
| إبلاغ الخادم أن الهاتف المسجَّل متصل (يمدّد الرمز 7 أيام ويعيد وقت الخادم) | `POST /api/v1/member/offline-code/device/contact` | العضو أو الحساب العائلي |
| النقاط وسجلها | `GET /api/v1/member/points`، `GET .../points/history` | العضو |
| الشركاء والخطط للزائر | `GET /api/v1/public/partners`، `GET /api/v1/public/membership-plans` | عام |

البائع لا يكتب المبلغ: يُسجَّل سعر الخطة وعملتها وقت الدفع. `requestId` يمنع تكرار البيع أو التجديد عند إعادة المحاولة. التجديد يضاف إلى المدة الباقية، أو يبدأ من اليوم إن كانت العضوية منتهية، والأشهر تُحسب بتقويم دمشق. حساب العضو يُنشأ معلقًا دون PIN، ولا يُفعَّل إلا عبر البطاقة والهاتف المطابق. العضو المنتهية عضويته يدخل ويرى رصيده مجمّدًا، دون رمز QR. رمز QR يُخزَّن ملخصه (hash) فقط، وكل رمز جديد يلغي ما قبله.

### رمز الاسترداد (V23)

قبل النشر طبّق ملف الترحيل `V23__member_recovery_code.sql` على قاعدة البيانات.

| العملية | المسار | من يملكها |
|---|---|---|
| أول رمز استرداد (ضمن إنشاء الحساب بالبطاقة) | `POST /api/v1/member/claim` يعيد الآن `200` مع `{"recoveryCode"}` بدل `204` | عام، بحدود المحاولات نفسها للدخول |
| إصدار رمز جديد (`currentPin`) | `POST /api/v1/member/recovery-code/rotation` يعيد `{"recoveryCode"}` | العضو |
| تعيين PIN جديد بالرمز (`username`, `recoveryCode`, `newPin`) | `POST /api/v1/auth/pin-reset` يعيد `{"recoveryCode"}` الجديد | عام، لحسابات الأعضاء المفعلة فقط |

الصيغة `RC-XXXX-XXXX-XXXX` من 31 رمزًا (بلا `0` و`O` و`1` و`I` و`L`)، ويُقبل إدخالها بأي حالة أحرف ومع مسافات أو شرطات أو دون `RC`. يُعرض الرمز مرة واحدة ولا يُخزَّن إلا ملخصه (bcrypt)، ولكل عضو رمز فعّال واحد يُستهلك بأول استخدام ناجح. الأعضاء الذين أُنشئ حسابهم قبل V23 يحصلون على أول رمز من مسار الإصدار. إعادة تعيين PIN من الإدارة تُلغي الرمز، وحذف الحساب يمحوه.

التعيين بالرمز ينهي كل الجلسات ويصفّر قفل PIN. `username` هو رقم الهاتف الدولي أو رقم العضوية. يخضع لحد المحاولات لكل عنوان IP مثل الدخول (بعدّاد مستقل) ولحد 4 كيلوبايت. تُحجز كل محاولة قبل فحص الرمز: خمس محاولات للحساب من العنوان نفسه خلال 15 دقيقة (ما بعدها يُرفض حتى بالرمز الصحيح)، وسقف 200 محاولة للحساب من كل العناوين خلال ساعة؛ النجاح يصفّر العدّادين. فلا يوقف عنوانٌ واحد استرداد صاحب الحساب من عنوان آخر، ويلزم لإبقاء السقف ممتلئًا نحو عشرة عناوين، وحتى مع استمرار المحاولات عند السقف يبقى احتمال تخمين رمز (نحو 59 بت) خلال سنة أقل من 1 من 100 مليار. العدّادان منفصلان عن قفل PIN. لا يُفحص أكثر من طلبين معًا (`RECOVERY_BUSY`)، ولا يُحجز اتصال قاعدة بيانات أثناء حساب الملخص. إصدار رمز جديد محدود بخمس مرات للعضو في الساعة (`RATE_LIMITED`). خلف وسيط (proxy) قد تظهر كل الطلبات بعنوان واحد، فيصبح حد العنوان مشتركًا.

ضياع الرد: بعد `claim` أو التعيين بالرمز يدخل العضو بـPIN الذي اختاره ثم يصدر رمزًا جديدًا (إعادة `claim` تعيد `ACCOUNT_ALREADY_CLAIMED`، وإعادة التعيين بالرمز القديم تعيد `INVALID_RECOVERY`). وبعد الإصدار يكفي طلبه مرة أخرى؛ كل طلب يلغي ما قبله.

الرموز: `INVALID_RECOVERY` (400، جواب واحد لكل رفض: حساب غير موجود، رمز خاطئ أو غير موجود، حساب ليس لعضو مفعّل، أو استرداد موقوف مؤقتًا)، `INVALID_REQUEST` (400)، `CURRENT_PIN_INCORRECT` (400)، `INVALID_CREDENTIALS` / `UNAUTHENTICATED` / `INVALID_TOKEN` (401)، `FORBIDDEN` (403)، `ACCOUNT_LOCKED` (423 مع `Retry-After`)، `REQUEST_TOO_LARGE` (413)، `RATE_LIMITED` (429 مع `Retry-After`)، `RECOVERY_BUSY` (503 مع `Retry-After`، أعد المحاولة بعد ثوانٍ)، `AUTH_UNAVAILABLE` / `SERVICE_UNAVAILABLE` (503). تُسجَّل في `identity_auth_events`: `RECOVERY_CODE_ISSUED`، `RECOVERY_CODE_ROTATED`، `RECOVERY_CODE_REVOKED`، `PIN_RECOVERY_SUCCESS`، `PIN_RECOVERY_FAILURE`، `PIN_RECOVERY_LOCKED`.

### صورة العضو

قبل النشر طبّق ملف الترحيل `V19__member_avatar.sql` على قاعدة البيانات.

JPEG أو PNG فقط حتى 2 ميغابايت (لا يُقبل WebP؛ يُرفض بـ`IMAGE_TYPE_NOT_ALLOWED`، وينطبق ذلك على صور المنتجات أيضًا)، ويُعرف النوع من محتوى الملف، ثم تُعاد الصورة بصيغة JPEG دون بيانات وصفية. الجواب `{"avatarUrl": "..."}`، ويعيده `GET /member/me` أيضًا (`null` إن لم توجد صورة). الرموز: `IMAGE_TOO_LARGE` (400، و413 فوق حد الطلب)، `IMAGE_TYPE_NOT_ALLOWED`، `IMAGE_UNREADABLE`، `AVATAR_CHANGE_LIMIT` (409 بعد 10 عمليات رفع ناجحة، أو 10 ملفات تعذرت معالجتها، خلال 24 ساعة)، `AVATAR_UPLOAD_IN_PROGRESS` (409 أثناء رفع آخر للعضو نفسه)، `IMAGE_STORAGE_FAILED` (502)، `IMAGE_STORAGE_NOT_CONFIGURED` (503)، `IMAGE_PROCESSING_BUSY` (503، أعد المحاولة بعد قليل). عند الرفض تبقى الصورة السابقة.

تُقبل من JPEG أجزاء الصور المعتادة فقط؛ أي علامة محجوزة أو نادرة، أو جدول لا يطابق طوله المعلن، تُرفض بـ`IMAGE_UNREADABLE`. ولكل حساب رفع صورة منتج واحد في الوقت نفسه، وإلا `409 IMAGE_UPLOAD_IN_PROGRESS` (ينطبق على الشريك وموظفيه، كل حساب على حدة). صورة العضو المستبدلة أو المحذوفة تُسجل للإزالة في معاملة العملية نفسها (`pending_object_deletions`، V21)؛ إن فشل التخزين أو لم يكن مهيأً تبقى معلقة وتعاد المحاولة (كل 5 دقائق، بانتظار يتضاعف حتى 6 ساعات، دون استسلام). يوقف المهمة `STORAGE_CLEANUP_ENABLED=false`.

مع التخزين المحلي (`STORAGE_LOCAL_DIR`) تُخدم الصورة من المسار العام `GET /api/v1/public/images/avatars/{memberId}/{file}`.

معالجة الصور (للأعضاء والمنتجات): أقصى بُعد للمصدر 12000 بكسل وأقصى مساحة 40 مليون بكسل. صور JPEG التدريجية (progressive) أو المقسمة إلى عدة مسحات أقصاها 8 ملايين بكسل و40 مسحة، وأنواع JPEG غير الشائعة (الحسابي، دون فقد، CMYK) مرفوضة. كل ما يتجاوز ذلك يُرفض بـ`IMAGE_UNREADABLE`، وتُعالج صورة واحدة في كل مرة وينتظر أربع غيرها حتى 10 ثوانٍ، وما زاد يُرفض بـ`IMAGE_PROCESSING_BUSY`. عدّاد الملفات المرفوضة ومنع الرفع المتزامن لصورة العضو محفوظان في ذاكرة الخادم (لكل نسخة تشغيل، ويصفّران عند إعادة التشغيل). يُطبَّق اتجاه EXIF في صور JPEG قبل إعادة الترميز.

### توجيه تخزين الصور إلى خدمة متوافقة مع S3

الخياران: Supabase Storage للتطوير، وCloudflare R2. لا يلزم تغيير في الشيفرة عند التبديل. أنشئ bucket برابط عام ومفتاح وصول، ثم اضبط متغيرات البيئة على الخادم وأعد تشغيله:

| المتغير | Supabase Storage | Cloudflare R2 |
|---|---|---|
| `STORAGE_S3_ENDPOINT` | `https://<project-ref>.storage.supabase.co/storage/v1/s3` | `https://<account-id>.r2.cloudflarestorage.com` |
| `STORAGE_S3_REGION` | منطقة المشروع كما تظهر في إعدادات S3، مثل `eu-central-1` | `auto` |
| `STORAGE_S3_BUCKET` | اسم الـbucket | اسم الـbucket |
| `STORAGE_S3_ACCESS_KEY_ID` | معرّف مفتاح الوصول | معرّف مفتاح الوصول |
| `STORAGE_S3_SECRET_ACCESS_KEY` | المفتاح السري (لا يوضع في المستودع) | المفتاح السري (لا يوضع في المستودع) |
| `STORAGE_PUBLIC_BASE_URL` | `https://<project-ref>.supabase.co/storage/v1/object/public/<bucket>/` | الرابط العام للـbucket ويبدأ بـ`https://` |

في Supabase: اجعل الـbucket عامًا دون أي سياسة (Policy)، وحدد النوع `image/jpeg` والحجم الأقصى 5 ميغابايت، وفعّل الاتصال عبر S3. مفتاح S3 يملك صلاحية كاملة على كل ملفات المشروع. في R2: يكفي مفتاح بصلاحية الكتابة والحذف على الـbucket. عند الانتقال من خدمة إلى أخرى تُنسخ الملفات بالأسماء نفسها؛ قاعدة البيانات تحفظ أسماء الملفات لا روابطها.

المتغيرات الستة كلها مطلوبة، ولا قيمة افتراضية لأي منها. إن نقص أحدها فلا يُستخدم S3: يعمل `STORAGE_LOCAL_DIR` إن كان مضبوطًا (للتطوير فقط)، وإلا يُرفض الرفع بـ`IMAGE_STORAGE_NOT_CONFIGURED`. الملفات المحفوظة محليًا لا تُنقل تلقائيًا. روابط الصور عامة لمن يعرفها، وقد تبقى نسخة مخزنة مؤقتًا بعد حذف الصورة: يومًا واحدًا لصور الأعضاء، وسنة لصور المنتجات.

## نقطة البيع (V12)

| العملية | المسار | من يملكها |
|---|---|---|
| ما يستطيعه البائع ومتاجره | `GET /api/v1/partner/sales/context` | الشريك أو موظفه |
| منتجات الفاتورة (معتمدة وظاهرة، بسعر العضو) | `GET /api/v1/partner/sales/stores/{storeId}/products` | الشريك أو `sale.confirm` |
| مسح العضو (QR أو البطاقة المطبوعة) | `POST /api/v1/partner/sales/scans` | الشريك أو `member.scan` |
| فاتورة منتجات أو بيع حر | `POST /api/v1/partner/sales` (`kind`: `PRODUCTS` أو `FREE`) | الشريك، أو `sale.confirm` للمنتجات و`sale.free` للبيع الحر |
| سجل المبيعات والإيصال | `GET /api/v1/partner/sales`، `GET .../{saleId}` | الشريك كل متاجره؛ `sale.read.branch` متاجره؛ `sale.read.own` مبيعاته |
| لوحة المبيعات (اليوم/7/30 يومًا بتوقيت دمشق) | `GET /api/v1/partner/sales/summary?days=&storeId=` | الشريك، أو `report.read.partner` أو `report.read.branch` |
| مشتريات العضو وتوفيره | `GET /api/v1/member/purchases` | العضو |

البيع معاملة واحدة: خصم النقاط من محفظة الشريك، وإضافتها للعضو، وإنقاص المخزون، والإيصال؛ تنجح معًا أو لا يحدث شيء. رمز QR يُستهلك عند المسح، والمسح الواحد لفاتورة واحدة خلال 5 دقائق وللبائع الذي مسح. رصيد المحفظة الناقص يرفض البيع (`INSUFFICIENT_WALLET_BALANCE`). خصم البيع الحر لا يقل عن الحد الأدنى، ونقاطه لا تقل عن 2% من الإجمالي قبل الخصم (لا حد أعلى سوى رصيد المحفظة). `requestId` يمنع البيع المكرر عند إعادة المحاولة، ونفس `requestId` بمحتوى مختلف يُرفض (`REQUEST_ID_REUSED`). العكس الوحيد هو إلغاء يوافق عليه العضو (V14 أدناه).

## إلغاء الفاتورة بموافقة العضو (V14)

| العملية | المسار | من يملكها |
|---|---|---|
| طلب الإلغاء (خلال 24 ساعة من البيع، سبب اختياري) | `POST /api/v1/partner/sales/{saleId}/cancellation` | الشريك أي فاتورة؛ الموظف ذو `sale.confirm` أو `sale.free` فواتيره فقط (`SALE_NOT_YOURS`) |
| الطلبات المنتظرة | `GET /api/v1/member/cancellations` | العضو |
| القبول أو الرفض (خلال 24 ساعة من الطلب) | `POST /api/v1/member/cancellations/{id}/accept` و`/reject` | العضو صاحب الفاتورة |

القبول معاملة واحدة: تُسحب النقاط من العضو (`INSUFFICIENT_MEMBER_POINTS` إن صرفها، ويبقى الطلب معلّقًا)، وتعود لمحفظة الشريك (`SALE_POINTS_RETURNED`)، ويعود المخزون، وتصير الفاتورة `CANCELLED`. التقارير وأكثر المنتجات وتوفير العضو تستثني الملغاة، والسجل يعرضها. تكرار نفس الجواب آمن. الرموز: `CANCEL_WINDOW_CLOSED`، `CANCEL_ALREADY_PENDING`، `CANCEL_REQUEST_EXPIRED`، `CANCEL_REQUEST_CLOSED`، `SALE_ALREADY_CANCELLED`.

## بحث المنتجات العام (V13)

`GET /api/v1/public/products?q=&categoryId=&cityId=&storeId=&minPrice=&maxPrice=&inStock=&sort=&offset=&limit=` بدون دخول. يعرض المنتجات المعتمدة والمنشورة في المتاجر النشطة لشركاء نشطين فقط. البحث في اسم المنتج ووصفه واسم المتجر، بتطبيع عربي (`jovx_ar_norm`: الهمزات، ى/ي، ة/ه، التشكيل). الترتيب `NEWEST` (افتراضي)، `PRICE_ASC`، `PRICE_DESC` (بسعر العضو)، `SAVING_DESC` (مبلغ التوفير)، `DISCOUNT_PERCENT_DESC` (نسبة الخصم ثم مبلغ التوفير)، `POINTS_DESC`، `NAME`، `RECOMMENDED` (ترتيب فتح المتجر: منتجات شركاء اليوم الذهبيين في قسم «شركاء مميزون» أولًا، ثم باقي الذهبيين فالفضي فالبرونزي فالعاديين؛ منتج من كل شريك بالدور، أربعة على الأكثر للشريك قبل أن يأخذ كل شريك حصته، مع تناوب التصنيفات، والنافد في الآخر؛ الترتيب ثابت طوال اليوم بتوقيت دمشق فتتتابع الصفحات بلا تكرار). كل عنصر يحمل `categoryId` و`discountPercent` (عدد صحيح مقرّب للأسفل). الصفحة 20 افتراضيًا و50 حدًا أقصى، مع `total`. القيم غير الصالحة: `INVALID_QUERY`.

`GET /api/v1/public/home/top-discounts?cityId=&limit=` بدون دخول: قائمة «أكبر الخصومات» في الصفحة الرئيسية مرتّبة وجاهزة للعرض كما هي (`{items:[…]}`، حتى 8، و`limit` من 1 إلى 8 يقتطع أول الخانات؛ غير ذلك `INVALID_QUERY`). القواعد (قرار المالك 2026-12-14 الذي حلّ محل قواعد القائمة في قرار 2026-11-30، الصنف `TopDiscounts`): الترتيب بنسبة الخصم الدقيقة ثم مبلغ التوفير ثم المعرّف؛ المؤهَّل منتج معتمد ومنشور ومتوفر (غير متتبَّع المخزون يُعد متوفرًا) في متجر وشريك نشطين وبخصم لا يقل عن `TOP_DISCOUNTS_MINIMUM_PERCENT` (الافتراضي 5)؛ كل شريك يظهر بمنتج واحد هو أكبر خصم عنده؛ في القائمة `TOP_SLOTS` = 4 خانات ثابتة للشركاء الأربعة الذين لمنتجهم الأفضل أكبر خصم، و`TURN_SLOTS` = 4 خانات بالدور لكل الشركاء الباقين: كل يوم يدخل 4 شركاء آخرين حتى يأخذ كل شريك مؤهَّل دوره ثم تبدأ الدورة من جديد، فلا يُترك أحد خارجًا (الباقون مرتَّبون بنص معرّف الشريك ونافذة اليوم من `p` خانة (خانات الدور التي يملؤها ذلك الحوض، و`TURN_SLOTS` للحوض الأول) تبدأ من الفهرس `floorMod(day * p, n)` وتلتفّ فتغطي الأيام المتتالية الحلقة كلها بالتساوي)؛ تغيير التقسيم لاحقًا بتعديل الرقمين في الصنف فقط؛ المنتجات الثمانية المختارة تُعرض من الأكبر خصمًا إلى الأصغر (الثابتة والدوّارة معًا)؛ شركاء `cityId` أولًا ثم تُكمَل الخانات الباقية (الثابتة ثم بالدور) من شركاء المدن الأخرى؛ اليوم هو تاريخ اليوم بتوقيت سوريا فتبقى القائمة نفسها للجميع طوال اليوم؛ الحقل `featured` ما زال `false` ولا قاعدة للشركاء المميزين في هذه القائمة، وكيف يدخلون فيها يُقرَّر مع المالك عند ربطهم (قرار المالك 2026-12-01 لا يربط الترتيب بتصنيف الشركاء، والمتغيّر فقط أن `points` المعروضة صارت نقاط العضو الفعلية: ما حدّده الشريك أو حدّ تصنيفه الأدنى أيهما أكبر). الترتيب يُحسب من العروض المؤهلة حاليًا، فقد يتغير خلال اليوم إذا نفد منتج أو ظهر شريك. المرشحون يُحفظون في Redis (`REDIS_URL`، الصنف `SharedCache`) ويُمسحون بعد حفظ أي تغيير يمسّ القائمة: مراجعة منتج أو تعديله أو إظهاره/إخفاؤه أو حذفه أو صوره، بلوغ المخزون الصفر أو عودته، اسم فئة، وتفعيل متجر أو شريك أو إيقافه أو تعديل متجر أو نسبة خصم الشريك (حدث `PartnerListingChanged`). بلا تغيير تنتهي صلاحيتهم بعد `TOP_DISCOUNTS_CACHE` (الافتراضي ساعة)، ولكل يوم سوري مدخل. التعديل المباشر في قاعدة البيانات لا يمسح شيئًا فينتظر انتهاء الصلاحية. إذا لم يُضبط `REDIS_URL` أو لم يُجب Redis تُحسب القائمة من قاعدة البيانات عند كل طلب ولا يفشل الطلب؛ بعد فشل يُترك Redis 30 ثانية، والمسح الذي لم يصل يُعاد قبل أي قراءة على النسخة نفسها من الخادم (النسخ الأخرى تنتظر انتهاء الصلاحية). الاتصال بـRedis يُفتح في الخلفية فلا ينتظره أي طلب، و`REDIS_URL` غير الصالح يُطفئ الذاكرة المشتركة ولا يمنع الإقلاع. أوامر Redis نفسها لم تُشغَّل على خادم Redis بعد. `REDIS_URL` بصيغة `redis://` أو `rediss://` (TLS) ويحمل كلمة المرور، فيُضبط في بيئة الخادم فقط.

**تصنيف الشركاء (V31، قرار المالك 2026-12-01).** الشريك (وكل متاجره) ذهبي أو فضي أو برونزي أو عادي. التصنيف يرفع حدّ النقاط الأدنى فقط: عادي 2% وبرونزي 4% وفضي 6% وذهبي 8% من السعر قبل الخصم، ويأخذ العضو الأكبر مما حدّده الشريك وحدّ التصنيف (الصنف `PartnerTier`؛ القيمة المخزَّنة للمنتج لا تُعدَّل أبدًا، وإنشاء المنتج وتعديله يبقيان على 2%). تُظهر النقاط الفعلية `/public/products` و`/public/stores/{id}/products` والخصومات الأعلى، ويتبعها الفرز `POINTS_DESC`، ويحملها الحقل `memberPoints` في عرض الشريك للمنتج؛ وتُخزَّن في `sale_lines.unit_points`، والتصنيف وقت البيع في `sales.partner_tier` (فارغ للشريك العادي). في البيع الحرّ: عدم إرسال `points` يعني حدّ التصنيف الأدنى، وأقل منه `POINTS_BELOW_MINIMUM`. يضبطه المسؤول فقط (`PUT /admin/partners/{id}/tier` أعلاه) بتاريخ انتهاء إلزامي لا يتجاوز 5 سنوات؛ الصلاحية تُحسب عند كل قراءة من التاريخ الدمشقي للساعة المحقونة (`Clock`) لا من `now()` في SQL، فلا مهمة ولا كتابة عند الانتهاء، ويبقى الصف كما هو. سجل التغييرات في `partner_tier_changes` (مع التصنيف السابق `old_tier`/`old_until`) ويُدقَّق في `partner_events` بـ`TIER_CHANGED`؛ وطلب لا يغيّر شيئًا (نفس التصنيف والتاريخ، أو `REGULAR` لشريك عادي) يردّ 204 دون أي كتابة. نص `q` بمحارف تحكم أو معامل بنوع خاطئ يردّ `INVALID_QUERY`.

`GET /api/v1/public/stores?q=&cityId=&categoryId=&tier=&sort=&lat=&lng=&offset=&limit=` بدون دخول: دليل المتاجر `{total, offset, limit, day, items}` (`limit` 1..50 والافتراضي 20، `offset` 0..10000، `q` حتى 100 حرف يطابق اسم المتجر أو اسم فئته أو اسم منتج بطبيعة عربية موحّدة، `tier` = `FEATURED` أو `GOLD` أو `SILVER` أو `BRONZE` أو `REGULAR`، `sort` = `DEFAULT` أو `NEAREST` أو `DISCOUNT_DESC` أو `NAME` أو `RANDOM`، و`seed` عدد صحيح من 0 إلى 2147483647؛ `lat` و`lng` معًا، و`NEAREST` يتطلبهما، و`RANDOM` يتطلب `seed`، وغير ذلك `INVALID_QUERY`). الترتيب الافتراضي (وكذلك مع البحث والمدينة والفئة) ذهبي ثم فضي ثم برونزي ثم عادي؛ داخل كل من الثلاثة الأولى يدور الشركاء يوميًا بالتناوب (ترتيب أساس بتاريخ دخول التصنيف ثم معرّف الشريك، وتزيحه خانة كل يوم دمشقي، فيرى الجميع الترتيب نفسه يومًا كاملًا؛ ومتاجر الشريك الواحد متجاورة)، والعاديون بالاسم ثم المعرّف؛ ودخول شريك أو خروجه من تصنيف يحرّك الترتيب مرة واحدة. ويُحسب التدوير على الصفوف بعد التصفية (`q` أو الفئة أو المدينة أو `tier`)، فقد يختلف مكان الشريك في قائمة مفلترة عنه في القائمة الكاملة أو في قسم الرئيسية؛ ومع `cityId` وحدها يتطابق مع الرئيسية. الأسماء تُرتَّب بترتيب عربي (التشكيل لا يفرّق الجيران). أي ترتيب صريح (`NEAREST` و`DISCOUNT_DESC` و`NAME` و`RANDOM`) يُحترم كما هو دون أولوية تصنيف أو تدوير. `sort=RANDOM&seed=N` يعرض الشركاء بترتيب شبه عشوائي يقرّره `seed` ومعرّف الشريك وحدهما (دون أولوية تصنيف ودون تدوير يومي، ومتاجر الشريك الواحد متجاورة بترتيب الاسم)، فالبذرة نفسها تعطي الترتيب نفسه في كل طلب وعلى كل خادم، وبذلك يمرّ `offset`/`limit` على قائمة ثابتة واحدة، وبذرة جديدة ترتيبًا جديدًا؛ والتصفية (`q` و`tier` و`cityId` و`categoryId` و`openNow` و`favouritesOnly`) تسبق الترتيب كما في بقية الترتيبات؛ و`seed` مع ترتيب آخر يُتجاهل لكنّ مداه يُفحص. الترتيب الافتراضي لم يتغيّر. الأمر نفسه على `GET /api/v1/member/stores`. `GET /api/v1/public/home/featured-partners?cityId=&limit=` (1..6، الافتراضي 6): بطاقة واحدة لكل شريك مميّز مرتّبة جاهزة `{storeId, name, categoryId, category, discountPercent, tier, pointsPercent, logoUrl, cityId, cityName, storeCount}` (لا يظهر معرّف الشريك)؛ و«عرض الكل» هو `/public/stores?tier=FEATURED` بالمدينة نفسها. `GET /public/partners` القديم باقٍ بلا تغيير ومُعلَّم `deprecated`. شعار المتجر `logoUrl` فارغ حاليًا.

## الشريك والموظف والإدارة: إضافات 2026-11-21

| العملية | المسار | من يملكها |
|---|---|---|
| ما يراه الحساب في تطبيق الشريك (المتاجر والصلاحيات) | `GET /api/v1/partner/workspace` | الشريك أو موظفه |
| إعادة تعيين PIN شريك نسيه (تنهي كل جلساته) | `PUT /api/v1/admin/partners/{id}/pin` | SUPER_ADMIN أو `partner.pin.reset` |

## دورة حياة الشريك، وفريقه، وتقرير النقاط (V16)

| العملية | المسار | من يملكها |
|---|---|---|
| إيقاف الشريك (بسبب) أو إعادة تفعيله | `PUT /api/v1/admin/partners/{id}/status` (`ACTIVE` أو `SUSPENDED`) | SUPER_ADMIN أو `partner.suspend` |
| إنهاء الشريك نهائيًا (بسبب) | `POST /api/v1/admin/partners/{id}/termination` | SUPER_ADMIN فقط |
| رؤية فريق الشريك | `GET /api/v1/admin/partners/{id}/employees` | من يقرأ الشركاء (`partner.create` أو `partner.store.manage` أو `partner.suspend` أو `partner.tier.manage`) |
| منح الشريك (كل متاجره) تصنيفًا ذهبيًا أو فضيًا أو برونزيًا بتاريخ انتهاء إلزامي، أو إعادته عاديًا فورًا (`REGULAR` بلا تاريخ) | `PUT /api/v1/admin/partners/{id}/tier` بجسم `{tier, expiresOn}` (آخر يوم بتوقيت دمشق؛ يعود عاديًا تلقائيًا بنهايته دون مهمة أو كتابة) | SUPER_ADMIN أو `partner.tier.manage` (الصلاحية 45، مستوى ADMIN، V31) |
| إيقاف موظف شريك أو رفع إيقاف الإدارة | `PUT /api/v1/admin/partners/{id}/employees/{userId}/status` | SUPER_ADMIN أو `partner.suspend` |
| تقرير النقاط لفترة (أيام دمشق، افتراضيًا الشهر الحالي) | `GET /api/v1/admin/wallets/report?from=&to=` | SUPER_ADMIN أو `wallet.manage` |

الإيقاف يوقف دخول الشريك وكل موظفيه فورًا (الأهلية تُفحص في كل طلب)، ويوقف البيع، ويجمّد المحفظة، ويخفي المتاجر والمنتجات. الإنهاء نهائي (`PARTNER_TERMINATED` لأي إعادة تفعيل)، ويبقى رصيد المحفظة مجمدًا كسجل. إيقاف الإدارة لموظف لا يرفعه الشريك (`EMPLOYEE_SUSPENDED_BY_ADMINISTRATION`). التقرير: اشترى = شحن معتمد (بطلب أو مباشر)، منح = نقاط البيع بعد طرح الملغاة، أعاد = إرجاع معتمد، والرصيد الحالي.

## الإشعارات (V15)

| العملية | المسار | من يملكها |
|---|---|---|
| تسجيل الجهاز / إلغاؤه عند الخروج | `PUT /api/v1/devices/token`، `POST /api/v1/devices/token/removal` | العضو أو الشريك |
| صندوق الإشعارات، قراءة واحد، قراءة الكل | `GET /api/v1/notifications`، `POST .../{id}/read`، `POST .../read-all` | العضو أو الشريك |
| تسجيل حدث على إشعار (V24) | `POST /api/v1/notifications/{id}/events` | صاحب الإشعار فقط (العضو أو الشريك) |
| تشغيل أنواع الإشعارات وإيقافها | `GET/PUT /api/v1/admin/notification-settings` | SUPER_ADMIN |
| رسالة لشريك أو لكل الشركاء النشطين | `POST /api/v1/admin/partner-messages` (للنسخ القديمة) | SUPER_ADMIN أو `notification.manage` |
| رسالة لكل الأعضاء النشطين أو الشركاء أو شريك واحد (V17) | `POST /api/v1/admin/messages` (`audience`: `MEMBERS` أو `PARTNERS`) | SUPER_ADMIN أو `notification.manage` |
| سجل الرسائل وأرقام الوصول لآخر 7 أيام | `GET /api/v1/admin/messages`، `GET /api/v1/admin/notification-stats` | SUPER_ADMIN أو `notification.manage` |
| كتم نوع للعضو أو الشريك (Push فقط، يبقى في الصندوق) | `GET/PUT /api/v1/notifications/preferences` | العضو أو الشريك |
| صندوق أسبوع واحد مع أعداد غير المقروء (V26) | `GET /api/v1/notifications/weekly?weekOffset=&beforeCreatedAt=&beforeId=&limit=` | العضو أو الشريك |
| مفاتيح الـPush حسب التصنيف وساعات الهدوء (V26) | `GET/PUT /api/v1/notifications/settings` | العضو |

كل إشعار صف في الصندوق يُكتب في معاملة العملية نفسها، ونسخة Push تنتظر في `notification_outbox` وتُرسل بعد الالتزام (كل 10 ثوانٍ، `SKIP LOCKED`، إعادة محاولة حتى 6 مرات). بلا `FIREBASE_SERVICE_ACCOUNT_BASE64` تبقى في الصندوق فقط (`SKIPPED`). موظفو الشريك والإدارة لا يتلقون إشعارات (قرار 31). تنبيه الرصيد المنخفض يوميًا 9:00 بتوقيت دمشق، مرة واحدة لكل شريك في اليوم. تذكير انتهاء العضوية 10:00 دمشق قبل 7 أيام ويوم الانتهاء، مرة واحدة لكل مرحلة؛ وبيع العضوية وتجديدها يرسلان `MEMBERSHIP_RENEWED`. الإشعارات الأقدم من 90 يومًا تُحذف يوميًا 03:00. بيانات الـPush تحمل `kind` ليفتح التطبيق المكان الصحيح، على قناتي `jovx_general` و`jovx_important`. متغيرات: `FIREBASE_SERVICE_ACCOUNT_BASE64`، `NOTIFICATIONS_DISPATCH_ENABLED`، `LOW_BALANCE_ALERTS_ENABLED`. الدليل: `docs/firebase-setup-ar.md` في مساحة العمل.

أحداث الإشعار (V24، طبّق الترحيل قبل النشر): الجسم `{"eventType": "OPENED"|"CLICKED"|"DESTINATION_OPENED", "metadata": {..}}` والرد 204. يُسجَّل كل نوع مرة واحدة لكل إشعار، والتكرار يُتجاهل (الأول يبقى). من ليس صاحب الإشعار يتلقى 404 `NOTIFICATION_NOT_FOUND` نفسها التي يتلقاها المعرّف المجهول. `metadata` اختيارية: كائن مسطح، حتى 10 مفاتيح من `[A-Za-z0-9_.-]` بطول 1 إلى 40، والقيم نص (حتى 200 محرف بلا NUL) أو منطقي أو عدد صحيح ضمن 64 بت (لا `null` ولا مصفوفات ولا كائنات)، وحجمها كـJSON مضغوط حتى 1024 بايت (UTF-8)، وإلا 400 `INVALID_EVENT_METADATA`. لا تُعاد في أي رد ولا تُكتب في السجلات. الأحداث لا تغيّر `read_at`، فالقراءة تبقى عبر `/read`. تُحذف الأحداث مع إشعارها (تنظيف 90 يومًا وحذف الحساب). `GET /api/v1/admin/notification-stats` يضيف `events` (`opened` و`clicked` و`destinationOpened`) لإشعارات آخر 7 أيام.

### الصندوق الأسبوعي والتصنيفات وإعدادات الـPush (V26)

قبل النشر طبّق ملف الترحيل `V26__member_notification_settings.sql` (بعد `V25`).

**الأسبوع** من السبت 00:00 إلى السبت التالي بتوقيت دمشق. `weekOffset` من 0 (الحالي) إلى 5200 إلى الوراء، و`limit` من 1 إلى 100 (30 افتراضيًا)، والترتيب الأحدث أولًا ثم المعرّف. الجواب `{weekStart, weekEnd, items, hasMore, nextBeforeCreatedAt, nextBeforeId, unread}`. ما دام `hasMore` صحيحًا أعد `nextBeforeCreatedAt` و`nextBeforeId` **كما وصلا** (الوقت نص بدقة الميكروثانية، فلا تحوّله) في `beforeCreatedAt` و`beforeId` مع `weekOffset` نفسه. `weekOffset` محسوب من الأسبوع الحالي: إن مرّ السبت 00:00 بين صفحتين صار المؤشر خارج الأسبوع الذي يشير إليه الرقم، فالرد `INVALID_CURSOR` وعلى التطبيق **البدء من الصفحة الأولى**. القراءة لا تعلّم شيئًا. الرموز (400): `INVALID_WEEK`، و`INVALID_CURSOR` إن أُرسل أحد الجزأين فقط أو كان مشوّهًا أو كان الوقت خارج الأسبوع.

**غير المقروء** `unread` يشمل كل الأسابيع: `total` كل غير المقروء، و`support` ردود الدعم (`SUPPORT_REPLY`)، و`jovx` رسائل الإدارة (`MEMBER_MESSAGE`، وللشريك `ADMIN_MESSAGE`)، و`store` و`rewards` صفر دائمًا (لا مصدر لهما بعد). تعليم محادثة الدعم مقروءة (`/member/support/tickets/{id}/read`) يعلّم إشعارات ردودها أيضًا؛ ومع `upToMessageId` تُعلَّم إشعارات الردود المكتوبة حتى وقت تلك الرسالة فقط.

**كل إشعار** (في الصندوق القديم والأسبوعي) يحمل `category` و`actionType` و`actionValue` و`priority` يشتقها الخادم من `kind`، وتحملها بيانات الـPush بالأسماء نفسها مع `kind` و`notificationId`:

| `kind` | `category` | `actionType` | `actionValue` | `priority` |
|---|---|---|---|---|
| `MEMBERSHIP_RENEWED`، `MEMBERSHIP_EXPIRING`، `FAMILY_ACCOUNT_REMOVED` (أزالت الإدارة حسابًا عائليًا، V29) | `MEMBERSHIP` | `membership` | فارغ | `NORMAL` |
| `SUPPORT_REPLY` | `SUPPORT` | `support` | معرّف التذكرة | `NORMAL` |
| `SALE_RECEIPT` | `SAVINGS` | `savings` | فارغ | `NORMAL` |
| `SALE_CANCEL_REQUESTED` | `ACCOUNT` | `savings` (لا شاشة إلغاء؛ `data.cancellationId` باقٍ) | فارغ | `HIGH` |
| `MEMBER_MESSAGE` | `GENERAL` | `none` | فارغ | `NORMAL` |
| `LOW_BALANCE`، `WALLET_REQUEST_RESULT` (شريك) | `ACCOUNT` | `partner_wallet` | فارغ | `NORMAL` |
| `SALE_CANCEL_RESULT` (شريك) | `ACCOUNT` | `none` | فارغ | `NORMAL` |
| `PRODUCT_REVIEWED` (شريك) | `STORE` | `none` | فارغ | `NORMAL` |
| `ADMIN_MESSAGE` (شريك) | `GENERAL` | `partner_notifications` | فارغ | `NORMAL` |

**قناة الإشعار المهمة:** على التطبيق اختيارها بحسب `priority` (`HIGH`) وحده، **لا** بحسب `category` المساوي `ACCOUNT`، فهذا التصنيف يضم أيضًا إشعارات عادية (محفظة الشريك ونتيجة طلب الإلغاء).

**الإعدادات** (للعضو وحده) جسمها كامل في القراءة والحفظ: `{"offers", "partners", "prizes", "store", "savings", "orders", "support": true|false, "quietHours": {"enabled", "start": "HH:mm", "end": "HH:mm"}}`. قبل أول حفظ: كل التصنيفات مفعلة وساعات الهدوء متوقفة (22:00 إلى 08:00). التصنيف المتوقف يمنع **الـPush فقط** ويبقى الإشعار في الصندوق (`SKIPPED` بسبب `CATEGORY_OFF`). `offers` و`partners` و`prizes` و`store` و`orders` تُحفظ ولا يوجد بعد ما يرسل ضمنها. العضوية والحساب (ومعها رسائل الإدارة) بلا مفاتيح. كتم النوع عبر `/preferences` يبقى ساريًا: يُمنع الـPush إن كان النوع مكتومًا **أو** تصنيفه متوقفًا.

**ساعات الهدوء** بتوقيت دمشق، البداية داخلة والنهاية خارجة، وقد تعبر منتصف الليل؛ مدتها 16 ساعة على الأكثر (حتى تبقى 8 ساعات من كل يوم يخرج فيها المؤجل)؛ تساوي البداية والنهاية أو تجاوز 16 ساعة مرفوض حتى وهي متوقفة (`400 INVALID_QUIET_HOURS`)، والحقل الناقص أو الوقت بغير `HH:mm` `400 INVALID_REQUEST`. تُفحص **لحظة الإرسال** (وعند كل إعادة محاولة): يؤجَّل الـPush دون استهلاك محاولة (`last_error=QUIET_HOURS`) إلى نهاية النافذة أو 15 دقيقة، أيهما أقرب، ثم يُفحص من جديد، **ما عدا طلب إلغاء الفاتورة**. الصفوف المؤجلة لا تأخذ مكانًا في دفعة الإرسال (20)، والدورة الواحدة تفحص 500 صف على الأكثر، وكل صف يُقفل ويُعالج ويُلتزم في معاملة مستقلة. حفظ الإعدادات يعيد المؤجلات مستحقة فورًا ليُطبَّق عليها الجديد، وما يعالجه المرسل في تلك اللحظة يُعاد فحصه خلال 15 دقيقة. المؤجل يُحسب `pending` في إحصاءات الإدارة. إن قرأ العضو الإشعار داخل التطبيق وهو مؤجل بسبب ساعات الهدوء فلا يُرسل له Push (`SKIPPED` بسبب `READ_WHILE_QUIET`).

`PUT /api/v1/devices/token` يقبل الآن `appVersion` (حتى 64) و`locale` (حتى 32) اختياريين دون محارف تحكم؛ يُحفظان فقط، وكل تسجيل يستبدل ما سبقه (غيابهما يمحوهما). حذف الحساب يمحو إعدادات الـPush.

## المستندات القانونية (V20)

| العملية | المسار | من يملكها |
|---|---|---|
| قراءة الشروط والأحكام أو سياسة الخصوصية | `GET /api/v1/public/legal-documents/{key}?locale=ar` (`terms` أو `privacy`) | عام |
| النسخة الحالية لكل مستند ولغة | `GET /api/v1/admin/legal-documents` | SUPER_ADMIN أو `legal.manage` |
| سجل نسخ مستند بلغة واحدة (20 في الصفحة، الأحدث أولًا) | `GET /api/v1/admin/legal-documents/{key}/versions?locale=ar&before=` | SUPER_ADMIN أو `legal.manage` |
| نشر نسخة جديدة | `PUT /api/v1/admin/legal-documents/{key}` بالحقول `locale` و`title` و`body` و`expectedVersion` | SUPER_ADMIN أو `legal.manage` |

قبل النشر طبّق ملف الترحيل `V20__legal_documents.sql`. الجواب العام `{key, locale, title, body, version, updatedAt}`، والنص عادي UTF-8 تفصل بين فقراته سطر فارغ. اللغات `ar` (الافتراضية) و`ku` و`en`، والعربية وحدها مضافة مسبقًا بنص التطبيق دون تغيير؛ اللغة غير المنشورة أو غير المعروفة تُجاب بالعربية ويذكر `locale` اللغة المعادة. كل نشر صف جديد لا يُعدّل ولا يُحذف، ويسجل الناشر والوقت. `expectedVersion` هو رقم النسخة الحالية (و0 لأول نشر بلغة)؛ إن نشر غيرك قبلك فالرد `409 LEGAL_DOCUMENT_VERSION_CONFLICT`. إعادة الطلب نفسه لا تنشئ نسخة جديدة. العنوان حتى 200 حرف والنص حتى 50000، وتُحذف المسافات من الطرفين وتوحَّد نهايات الأسطر. بقية الرموز: `LEGAL_DOCUMENT_NOT_FOUND` (404)، `UNSUPPORTED_LOCALE`، `LEGAL_TITLE_INVALID`، `LEGAL_BODY_INVALID`، `INVALID_REQUEST` (400).

## حذف الحساب (V21)

| العملية | المسار | من يملكها |
|---|---|---|
| آخر طلب حذف للعضو (`{"request": null}` إن لم يطلب قط) | `GET /api/v1/member/account-deletion` | العضو |
| طلب حذف الحساب بالرمز الحالي `{currentPin, source?}` (`APP` افتراضيًا أو `WEB`) | `POST /api/v1/member/account-deletion` | العضو |
| إلغاء الطلب ما دام `PENDING` | `POST /api/v1/member/account-deletion/cancellation` | العضو |
| قائمة الطلبات، الأحدث أولًا (`?status=&limit=&offset=`) | `GET /api/v1/admin/account-deletions` | SUPER_ADMIN أو `account.deletion.manage` |
| بدء المعالجة (يمنع إلغاء العضو) | `POST /api/v1/admin/account-deletions/{id}/processing` | SUPER_ADMIN أو `account.deletion.manage` |
| إتمام الحذف (لا رجعة فيه) | `POST /api/v1/admin/account-deletions/{id}/completion` | SUPER_ADMIN أو `account.deletion.manage` |
| تسجيل تعذر التنفيذ `{errorCode}` ثم يمكن للعضو الطلب من جديد | `POST /api/v1/admin/account-deletions/{id}/failure` | SUPER_ADMIN أو `account.deletion.manage` |

قبل النشر طبّق ملف الترحيل `V21__account_deletion.sql`. الحالات: `PENDING` ثم `PROCESSING` ثم `COMPLETED`؛ و`PENDING` إلى `CANCELLED`؛ و`PENDING` أو `PROCESSING` إلى `FAILED`. للحساب طلب مفتوح واحد، وإعادة الطلب تعيده نفسه (مع التحقق من الرمز كل مرة)، وكل انتقال إداري يتكرر دون أثر. الإتمام يتطلب `PROCESSING`. الرمز الخاطئ يُحسب في عدّاد قفل الدخول نفسه ويُحفظ رغم فشل الطلب.

الإتمام معاملة واحدة: تُلغى كل الجلسات؛ يُمحى الاسم (يحل محله «حساب محذوف») ورقم الهاتف (فيصبح متاحًا لعضوية جديدة ببطاقة جديدة) وتاريخ الميلاد ومرجع الصورة وبيانات الدخول؛ تنتهي العضوية وتُوقف البطاقة نهائيًا وتُحذف رموز QR؛ تُصفّر النقاط بحركة `ACCOUNT_DELETED` دون تعديل السجل؛ يُحذف صندوق الإشعارات والـPush والأجهزة وإعدادات الكتم وإعدادات الـPush وساعات الهدوء؛ تُحذف تذاكر خدمة العملاء ورسائلها؛ يُمحى الموقع المحفوظ ووقت سحب الموافقة عليه؛ تُغلق طلبات إلغاء الفواتير المعلقة وتُمحى أسبابها النصية. تبقى المدفوعات (ومنها خانة المرجع النصية) والفواتير وسجلا النقاط والمحافظ وسجلات التدقيق دون هوية. تُسجل الصورة المخزنة للإزالة داخل المعاملة نفسها وتُحذف بعد الالتزام؛ إن فشل الحذف أو توقف الخادم أو لم يكن التخزين مهيأً تعيد المهمة المجدولة المحاولة حتى تنجح. قاعدة البيانات نفسها ترفض أي تعديل على حساب محذوف.

الرموز: `CURRENT_PIN_INCORRECT` (400)، `ACCOUNT_LOCKED` (423 مع `Retry-After`)، `INVALID_REQUEST` (400)، `DELETION_REQUEST_NOT_FOUND` (404)، `DELETION_REQUEST_NOT_CANCELLABLE`، `DELETION_REQUEST_NOT_PROCESSING`، `DELETION_REQUEST_CLOSED`، `DELETION_TARGET_NOT_MEMBER` (409). وفي المبيعات: `MEMBER_ACCOUNT_DELETED` (409) عند طلب إلغاء فاتورة لعضو حُذف حسابه.

## خدمة العملاء (V22)

| العملية | المسار | من يملكها |
|---|---|---|
| تذاكر العضو، الأحدث نشاطًا أولًا (`?limit=&offset=`) مع `unreadCount` | `GET /api/v1/member/support/tickets` | العضو |
| فتح تذكرة `{requestId, subject, body}` | `POST /api/v1/member/support/tickets` | العضو |
| تذكرة ورسائلها (`?before=&limit=`) | `GET /api/v1/member/support/tickets/{id}` | العضو |
| رد `{requestId, body}` | `POST /api/v1/member/support/tickets/{id}/messages` | العضو |
| تعليم ردود الدعم مقروءة (`?upToMessageId=` اختياري) | `POST /api/v1/member/support/tickets/{id}/read` | العضو |
| إغلاق التذكرة | `POST /api/v1/member/support/tickets/{id}/closure` | العضو |
| كل التذاكر (`?status=&limit=&offset=`) مع اسم العضو ورقمه وهاتفه | `GET /api/v1/admin/support/tickets` | SUPER_ADMIN أو `support.manage` |
| تذكرة ورسائلها | `GET /api/v1/admin/support/tickets/{id}` | SUPER_ADMIN أو `support.manage` |
| رد الدعم `{requestId, body}` | `POST /api/v1/admin/support/tickets/{id}/messages` | SUPER_ADMIN أو `support.manage` |
| تعليم رسائل العضو مقروءة (`?upToMessageId=` اختياري) | `POST /api/v1/admin/support/tickets/{id}/read` | SUPER_ADMIN أو `support.manage` |
| إغلاق / إعادة فتح | `POST /api/v1/admin/support/tickets/{id}/closure`، `.../reopening` | SUPER_ADMIN أو `support.manage` |

قبل النشر طبّق ملف الترحيل `V22__support_tickets.sql`. الحالات: `WAITING_SUPPORT` (آخر رسالة من العضو)، `WAITING_MEMBER` (آخر رسالة من الدعم)، `CLOSED`. العضو والإدارة يغلقان، والإدارة وحدها تعيد الفتح، فتعود الحالة بحسب كاتب آخر رسالة. لا رد على تذكرة مغلقة من الطرفين. القراءة (`GET`) لا تغيّر شيئًا: على التطبيق استدعاء `.../read?upToMessageId=<أحدث رسالة معروضة>` عند عرض المحادثة، فتبقى الأحدث منها غير مقروءة؛ دون المعامل تُعلَّم كلها، ومعرّف ليس من التذكرة نفسها يُجاب `400 INVALID_REQUEST`. علامة قراءة الإدارة مشتركة بين كل المشرفين. تذكرة عضو آخر تُجاب `404`.

الرسائل تعود من الأقدم إلى الأحدث، آخر 50 (حتى 100)؛ ما دام `hasMore` صحيحًا مرّر `before=<معرّف أول رسالة وصلت>`. العنوان سطر واحد حتى 120 حرفًا والنص حتى 4000 بعد حذف المسافات من الطرفين وتوحيد نهايات الأسطر، ورموز التحكم مرفوضة، ويُرفض في العنوان أيضًا فاصلا السطر والفقرة (U+2028 وU+2029) ورموز تضمين اتجاه النص وتجاوزه وعزله (U+202A–U+202E وU+2066–U+2069). الحدود: 3 تذاكر غير مغلقة للعضو (تسري على إعادة الفتح أيضًا)، و20 رسالة من العضو في كل ساعة متحركة (فتح التذكرة يُحسب رسالة)؛ ردود الدعم بلا حد. إعادة الطلب بنفس `requestId` تعيد النتيجة نفسها دون كتابة جديدة.

رد الدعم يرسل إشعار `SUPPORT_REPLY` في المعاملة نفسها، بنص عام لا يحوي العنوان ولا الرسالة، و`data.ticketId`، وتعليم العضو للمحادثة مقروءة يعلّمه مقروءًا (V26). للعضو كتم الـPush الخاص به، ولـSUPER_ADMIN إيقاف النوع. إتمام حذف الحساب يحذف تذاكر العضو ورسائلها كلها.

الرموز: `SUPPORT_TICKET_NOT_FOUND`، `MEMBER_NOT_FOUND` (404)، `SUPPORT_TICKET_CLOSED`، `SUPPORT_TICKET_LIMIT_REACHED`، `SUPPORT_MESSAGE_LIMIT_REACHED`، `REQUEST_ID_REUSED` (409)، `SUPPORT_SUBJECT_INVALID`، `SUPPORT_MESSAGE_INVALID`، `INVALID_REQUEST` (400).

## موقع العضو المحفوظ (V25)

| العملية | المسار | من يملكها |
|---|---|---|
| متى حُفظ الموقع: `{"location": {accuracyMeters, capturedAt, savedAt}}` أو `{"location": null}` | `GET /api/v1/member/location` | العضو |
| حفظ الموقع `{latitude, longitude, accuracyMeters, capturedAt, consent}` بدل السابق، والجواب كجواب القراءة | `PUT /api/v1/member/location` | العضو |
| سحب الموافقة وحذف الموقع (`204`، ويتكرر دون خطأ) | `DELETE /api/v1/member/location` | العضو |
| تقرير اليوم: أعداد الأعضاء حسب المنطقة | `GET /api/v1/admin/reports/member-locations` | SUPER_ADMIN أو `member.location.report` |

قبل النشر طبّق ملف الترحيل `V25__member_location.sql`. يُرسل التطبيق الموقع فقط حين يلمس العضو البطاقة ويوافق، و`consent` يجب أن يكون القيمة المنطقية `true` نفسها (لا `"true"` ولا `1`). **لا يعيد أي مسار إحداثيات عضو**، لا للعضو ولا لغيره، لأن من يعيد تعيين رمز العضو (`member.manage`) يستطيع الدخول بحسابه. يُحفظ لكل عضو **آخر موقع فقط**: كل حفظ يستبدل السابق، ولا سجل تاريخي، ولا تُكتب الإحداثيات في سجلات التدقيق أو رسائل الخطأ، والخادم لا يسجلها؛ لذلك لا تفعّل في الإنتاج مستوى `DEBUG`/`TRACE` لمعالجة الطلبات أو SQL، ولا تسجيل الجمل في قاعدة البيانات، فقد تتضمن قيمًا. تُقرَّب الإحداثيات إلى 4 خانات عشرية (نحو 11 مترًا) والدقة إلى متر كامل لأعلى.

الحدود: خط العرض بين -90 و90 والطول بين -180 و180، والدقة أكبر من 0 وحتى 10000 متر. `capturedAt` لا يزيد عمره على 10 دقائق ولا يسبق ساعة الخادم بأكثر من دقيقتين. لقطة ليست أحدث من المحفوظة (إعادة إرسال أو طلب متأخر) لا تغيّر شيئًا. لكل عضو في الساعة (نافذة ثابتة): 10 مرات حفظ مغيِّرة، و60 طلب حفظ أو حذف مهما كانت نتيجته (المرفوض وإعادة الإرسال منها؛ الجسم غير الصالح شكلًا يُرفض قبل العدّ)، وبعدها `429 RATE_LIMITED` مع `Retry-After`. الحذف يُحتسب ولا يُرفض أبدًا.

**بعد سحب الموافقة** يُحفظ وقت السحب فقط (دون موقع)، وتُرفض بـ`409 LOCATION_CAPTURE_BEFORE_WITHDRAWAL` كل لقطة لا يتأخر `capturedAt` فيها عن وقت السحب بأكثر من دقيقتين، فلا يعيد طلب حفظ متأخر الموقع المحذوف حتى من هاتف ساعته متقدمة ضمن السماح. النتيجة: حفظ جديد حقيقي بعد الحذف مباشرة يُرفض أيضًا؛ على التطبيق انتظار دقيقتين (أكثر إن كانت ساعة الهاتف متأخرة) ثم أخذ لقطة جديدة. هاتف تتقدم ساعته بأكثر من دقيقتين خارج هذا الضمان. تكرار الحذف يجدّد وقت السحب. إتمام حذف الحساب يمحو الموقع ووقت السحب.

**تقرير الإدارة** إحصاءات فقط، دون موقع أو رقم أو اسم لعضو، ودون مرشحات: شبكة ثابتة بمربعات 0.1 درجة (نحو 11 × 9 كم في سوريا) يُعرَّف كل منها بزاويته الجنوبية الغربية (`southLatitude`، `westLongitude`). يُحتسب من له حساب `ACTIVE` وعضوية سارية وبطاقة مسندة غير موقوفة وغير محذوف. المربع الأقل من 5 أعضاء لا يظهر، وكل عدد يُقرَّب **لأسفل** إلى مضاعف 5، ومنه `suppressedMemberCount` (أعضاء المربعات المخفية معًا)، ولا يُنشر مجموع دقيق. يُحسب التقرير **مرة واحدة على الأكثر في كل يوم بتوقيت دمشق** عند أول طلب (والطلبات المتزامنة تحصل على اللقطة نفسها)، و`generatedAt` وقت اللقطة. لا يُخزَّن إلا الناتج المحجوب والمقرّب، لأحدث لقطة فقط. لذلك لا يغيّر الحفظ أو الحذف أو حذف الحساب تقرير اليوم: تبقى مساهمة العضو المحذوف ضمن العدد المقرّب، دون أي بيانات شخصية، حتى يحل محلها تقرير يوم لاحق.

مخاطر متبقية: مقارنة تقريري يومين قد تُظهر أن عددًا عبر حدّ مضاعف 5، وصاحب أول طلب يختار لحظة اللقطة. ومن يملك `member.manage` مع صلاحية التقرير يستطيع بيع بطاقات لحسابات يتحكم بها ووضعها في مربع حتى يظهر، فيستدل على منطقة عضو آخر؛ **يوصى بعدم منح `member.location.report` لمن يملك `member.manage`** (النظام لا يمنع ذلك، وSUPER_ADMIN يملك الاثنين).

الرموز: `LOCATION_CONSENT_REQUIRED`، `LOCATION_COORDINATES_INVALID`، `LOCATION_ACCURACY_INVALID`، `LOCATION_CAPTURE_STALE`، `LOCATION_CAPTURE_IN_FUTURE`، `INVALID_REQUEST` (400)، `MEMBER_NOT_FOUND` (404)، `LOCATION_CAPTURE_BEFORE_WITHDRAWAL` (409)، `RATE_LIMITED` (429).

## البناء والاختبارات

```powershell
./mvnw.cmd verify
```

على Linux/macOS استخدم `./mvnw verify`.

آخر تحقق كامل في مساحة التطوير الأصلية (19 نوفمبر 2026): **121 اختبارًا ناجحًا، دون فشل أو تجاوز**، بعد إضافة العضوية والنقاط (V5). الاختبارات التي تحتاج PostgreSQL لا تعمل افتراضيًا: تحتاج `JOVX_POSTGRES_TEST_ADMIN_PASSWORD_FILE` وخادم الاختبار المحلي المعزول على المنفذ 15432؛ تتحقق عمدًا من مسار بياناته الأصلي وتنشئ قواعد اختبار مؤقتة. بدون هذه البيئة يتجاوز Maven اختبارات قاعدة البيانات، ولا يمثل نجاحه تحققًا كاملًا من التخزين.

لا توجد عمليات نشر تلقائي أو حسابات حقيقية أو بيانات إنتاج في هذا المستودع. إعداد جهاز تطوير جديد بالكامل وأتمتة اختبار PostgreSQL خارج مساحة التطوير الحالية يحتاجان إعدادًا مستقلًا.

## قواعد التصميم المفروضة باختبارات

- **أي مسار تحت `/api/v1` يتطلب تسجيل الدخول تلقائيًا.** المسارات العامة محددة صراحة في إعدادات الأمان: الدخول والتجديد والخروج، وفحص التحديثات، ودليل الشركاء والخطط العامة، واستلام البطاقة، وقراءة المستندات القانونية.
- **كل endpoint يعلن صلاحيته بـ`@PreAuthorize`.** الاختبار يفشل إذا أُضيف endpoint بلا صلاحية ولم يُعتمد صراحة كعام.
- **الخدمات لا تعتمد على طبقة الويب.** ترمي `DomainException` (نوع الخطأ ورمزه)، و`ApiErrors` وحده يحوّل نوع الخطأ إلى رمز HTTP.
- **الطبقات في كل وحدة:** controller لا يصل إلى repository، ولا SQL خارج repository.
