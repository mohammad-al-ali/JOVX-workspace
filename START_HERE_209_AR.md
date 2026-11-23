# خريطة تطبيق الإدارة 209
افتح المجلد الذي يحتوي على pubspec.yaml في Android Studio. للتجربة على هاتف متصل، نفّذ من Terminal:
```
flutter pub get
flutter run
```
لبناء نسخة اختبار: flutter build apk --debug. لا تحتاج إلى تشغيل ملفات backend لبناء التطبيق.

| القسم | مساره من مجلد المشروع | وظيفته |
|---|---|---|
| البداية | lib/main.dart | استعادة الجلسة وفتح شاشة الدخول أو التطبيق |
| التبويبات | lib/features/shell/admin_shell.dart | البار والتنقل والمزامنة |
| حساب المسؤول | lib/core/focus/ و lib/core/access/ | تحديد الأقسام المميزة وفحص صلاحية فتح الشاشة |
| الرئيسية | lib/features/dashboard/dashboard_screen.dart | عرض الطلبات أو رسائل الدعم |
| مهام المسؤول | lib/features/dashboard/commerce_home_tasks.dart | بطاقات المسؤولين الأربعة ومصادرها رغم اسم الملف |
| تحميل طابور العمل | lib/features/dashboard/home_work_controller.dart | قراءة الطلبات أو الرسائل وتحديثها |
| العضوية | lib/features/members/ و lib/features/cards/ و lib/features/codes/ | ملفات الأعضاء والعائلات والطلبات والتجديد والبطاقات والرموز |
| خدمة العملاء | lib/features/support/support_admin_screen.dart | فتح المحادثة والرد والإغلاق وإعادة الفتح |
| المتاجر | lib/features/commerce/ و lib/features/store/ و lib/features/partners/ و lib/features/grocery/ | تبويب المتجر وأدوات المنتجات والشركاء ودكان الحارة |
| المكافآت | lib/features/rewards/ و lib/features/daily_rewards/ و lib/features/ads/ و lib/features/points/ | السحوبات والجوائز وامسح واربح وشاهد واربح والنقاط |
| السجلات | lib/features/records/ | فهرس السجلات والانتقال إلى تفاصيلها |
| الاتصال | lib/data/admin_repository.dart ثم lib/core/network/admin_api.dart | تحويل عمليات الشاشة إلى طلبات للخادم ومعالجة الاتصال |
| الهوية البصرية | lib/core/theme/ و lib/core/brand/ و assets/ | الألوان والشعار والخطوط والصور |
| أندرويد والاختبارات | android/ و test/ | إعداد بناء التطبيق واختبارات Flutter |
| الخادم | backend/ و backend_snapshots/ | مصادر ونسخ مرجعية؛ وجودها في ZIP لا ينشرها |

مثال لتتبّع شكوى: قائمة الرئيسية في dashboard تقود إلى شاشة support. عند إرسال الرد تستدعي الشاشة supportAction في admin_repository، وهو يمرر الطلب عبر admin_api إلى الخادم. عند العودة تتحدث قائمة المحادثات.

إصدار 209 مبني على 208. أزيلت طلبات الملخص العام غير المستخدمة بعد التنقل وداخل العضوية، مع الإبقاء على التحقق عند تسجيل الدخول. صارت العودة من بطاقات المهام تحدّث مصادرها ذات الصلة فقط، وزر إعادة المحاولة خاص بالبطاقة المتعثرة. يفتح SC4 مخزون البطاقات عند الحاجة عوضًا عن تحميله للعد في الرئيسية.
