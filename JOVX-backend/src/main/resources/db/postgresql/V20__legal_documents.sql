-- Legal documents (terms and privacy policy) served by the API instead of the app bundle.
-- Every publication is a new row; rows are never changed or removed. The current document of a
-- (key, locale) pair is its highest version.
-- Only Arabic is seeded: the text is copied unchanged from the Member app
-- (lib/features/account/presentation/legal_document_screen.dart, owner approved). It is written as
-- E'' literals so the stored line breaks do not depend on how this file is checked out.

INSERT INTO permissions(id,"key",name_ar,description_ar,level,delegable_to_employee) VALUES
 (41,'legal.manage','إدارة المستندات القانونية','نشر نسخ جديدة من الشروط والأحكام وسياسة الخصوصية والاطلاع على سجل نسخها.','ADMIN',FALSE);

CREATE TABLE "legal_document_versions" (
    "document_key" varchar(20) NOT NULL,
    "locale" varchar(5) NOT NULL,
    "version" integer NOT NULL,
    "title" varchar(200) NOT NULL,
    "body" text NOT NULL,
    "published_at" timestamp(6) NOT NULL,
    -- Null only for a version seeded by a migration.
    "published_by" char(36) DEFAULT NULL,
    PRIMARY KEY ("document_key", "locale", "version"),
    CONSTRAINT "legal_document_versions_chk_key" CHECK ("document_key" IN ('terms','privacy')),
    CONSTRAINT "legal_document_versions_chk_locale" CHECK ("locale" IN ('ar','ku','en')),
    CONSTRAINT "legal_document_versions_chk_version" CHECK ("version" > 0),
    CONSTRAINT "legal_document_versions_chk_title" CHECK (char_length(btrim("title")) > 0),
    CONSTRAINT "legal_document_versions_chk_body"
        CHECK (char_length(btrim("body")) > 0 AND char_length("body") <= 50000),
    CONSTRAINT "legal_document_versions_chk_publisher" CHECK ("published_by" IS NOT NULL OR "version" = 1),
    CONSTRAINT "legal_document_versions_fk_published_by" FOREIGN KEY ("published_by") REFERENCES "users" ("id")
);

CREATE FUNCTION "legal_document_versions_immutable"() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    RAISE EXCEPTION 'legal document versions are immutable';
END
$$;
CREATE TRIGGER "legal_document_versions_no_change" BEFORE UPDATE OR DELETE ON "legal_document_versions"
    FOR EACH ROW EXECUTE FUNCTION "legal_document_versions_immutable"();
-- Row triggers do not fire on TRUNCATE.
CREATE TRIGGER "legal_document_versions_no_truncate" BEFORE TRUNCATE ON "legal_document_versions"
    FOR EACH STATEMENT EXECUTE FUNCTION "legal_document_versions_immutable"();

INSERT INTO "legal_document_versions"("document_key","locale","version","title","body","published_at") VALUES
 ('privacy','ar',1,'سياسة الخصوصية',
  E'سياسة الخصوصية\n\nتشرح هذه السياسة كيف تتعامل JOVX مع بيانات مستخدمي الخدمة ولماذا نحتاجها لتشغيل العضوية والخصومات والمتجر والتوصيل والإشعارات والدعم.\n\nالبيانات التي نعالجها\n\nقد تشمل: الاسم، رقم الهاتف، رقم العضوية ومعرّف البطاقة، الصورة الشخصية الاختيارية، سجل استخدام الخصومات، النقاط والتوفير، طلبات المتجر وعناوين التسليم التي يضيفها المستخدم، بيانات أفراد العائلة المصرح لهم، رسائل الدعم، معرّف الجهاز الخاص بالإشعارات، وسجلات أمنية وتقنية لازمة لحماية الخدمة ومنع إساءة الاستخدام.\n\nالموقع\n\nيُستخدم الموقع التقريبي أو الدقيق عند طلب المستخدم ميزات مثل الشركاء القريبين، الخريطة، اختيار موقع التسليم أو تسجيل موقع الشريك. في وضع مندوب التوصيل، وعندما يكون المندوب متصلًا ولديه رحلة توصيل نشطة فقط، قد يستمر تحديث الموقع الدقيق عند الانتقال إلى تطبيق آخر عبر خدمة موقع أمامية مع إشعار Android دائم. يتوقف التتبع عند انتهاء الرحلة أو التحول إلى غير متصل. إصدار JOVX الحالي لا يطلب إذن Android الدائم للموقع في الخلفية.\n\nالكاميرا والصور\n\nتُستخدم الكاميرا لمسح رموز البطاقة أو المعاملات. لا تُرفع صورة شخصية إلا إذا اختار المستخدم حفظها لحسابه.\n\nالإشعارات\n\nقد يسجل التطبيق رمز إشعارات خاصًا بالجهاز لإرسال إشعارات الخدمة مثل حالة الطلب، الجوائز، التنبيهات الأمنية أو الرسائل المهمة. لا نستخدم رمز الإشعارات لبيع البيانات أو مشاركتها لأغراض إعلانية خارج وظائف JOVX.\n\nكيف نستخدم البيانات\n\nلتفعيل العضوية والتحقق من أهلية الخصومات، احتساب التوفير والنقاط، تنفيذ الطلبات والتوصيل، عرض الخدمات القريبة، مزامنة الحساب بين الأجهزة، إرسال الإشعارات اللازمة، مكافحة الاحتيال وتقديم الدعم.\n\nالمشاركة\n\nلا نبيع بيانات المستخدمين. قد تُعالج البيانات عبر مزودي البنية التقنية اللازمين لتشغيل الخدمة، مثل الاستضافة وقاعدة البيانات وخدمة الإشعارات والخرائط أو الخدمات الشبكية التي يطلبها المستخدم، وبالقدر اللازم للوظيفة.\n\nالاحتفاظ\n\nنحتفظ بالبيانات ما دامت لازمة للحساب وتشغيل الخدمة. عند إكمال حذف الحساب تُحذف بيانات الحساب الشخصية وحساب الدخول. قد تبقى سجلات مالية أو أمنية أو تدقيقية محدودة بعد نزع الهوية عندما يكون الاحتفاظ بها لازمًا لتسوية المعاملات، مكافحة الاحتيال أو الالتزامات النظامية.\n\nحذف الحساب\n\nيمكن طلب حذف الحساب من داخل تطبيق JOVX أو من صفحة حذف الحساب حتى بعد إزالة التطبيق من الجهاز. يدعم مسار الحذف الحساب الأساسي وحساب فرد العائلة. بعد التحقق من الطلب ومعالجته يُغلق حساب الدخول وتُحذف البيانات الشخصية وفق ما هو موضح أعلاه.\n\nالتواصل\n\nللاستفسارات المتعلقة بالخصوصية استخدم مركز المساعدة والدعم داخل JOVX. ولطلبات حذف الحساب والبيانات استخدم صفحة الحذف الخارجية.\n\nآخر تحديث للنص المنشور: 24 أغسطس 2026',
  TIMESTAMP '2026-08-24 00:00:00'),
 ('terms','ar',1,'الشروط والأحكام',
  E'الشروط والأحكام\n\nباستخدام JOVX أنت توافق على استخدام الخدمة بطريقة مشروعة وعدم مشاركة رموز المسح أو بيانات الدخول مع أشخاص غير مخولين.\n\nالعضوية والمزايا\n\nتخضع الخصومات والمزايا لتوفر الشريك وشروط العرض الفعلية وقت الاستخدام. الشريك مسؤول عن خدمته أو منتجه، بينما JOVX يدير أهلية العضوية وتسجيل التوفير والنقاط.\n\nالمتجر والتوصيل\n\nالأسعار والمخزون والحالة النهائية للطلب تعتمد على البيانات المؤكدة في النظام. قد تُستخدم بيانات العنوان والموقع لتنفيذ خيار التسليم عند اختياره. في وضع المندوب قد يُستخدم الموقع أثناء رحلة التوصيل النشطة كما هو موضح في سياسة الخصوصية.\n\nالحساب والأمان\n\nالمستخدم مسؤول عن حماية PIN الخاص به. قد تُوقف بعض العمليات مؤقتًا عند اكتشاف محاولات دخول غير طبيعية أو استخدام مخالف.\n\nالعائلة\n\nصاحب العضوية الأساسية مسؤول عن دعوة أفراد العائلة المصرح لهم. لكل فرد حسابه المستقل بعد التفعيل، وتبقى الجوائز الشهرية وميزات الاستبدال المخصصة للبطاقة الأساسية خاضعة لقواعد JOVX المعلنة.\n\nإنهاء الخدمة وحذف الحساب\n\nيمكن للمستخدم طلب حذف حسابه وبياناته من داخل التطبيق أو من صفحة الحذف الخارجية. قد نحتفظ بسجلات مالية أو أمنية محدودة بعد نزع الهوية للأسباب الموضحة في سياسة الخصوصية.\n\nآخر تحديث للنص المنشور: 24 أغسطس 2026',
  TIMESTAMP '2026-08-24 00:00:00');
