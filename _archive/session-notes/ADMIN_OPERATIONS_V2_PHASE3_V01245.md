# JOVX Admin v0.12.45+166 — Operations V2 Phase 3 RC

التاريخ: 2026-09-08

## خط الأساس

- المصدر المباشر هو `JOVX Admin v0.12.44+165` الذي اجتاز بوابة Windows عند المستخدم.
- لا تحتوي هذه المرحلة أي تغيير في Backend أو SQL أو عقود API أو منطق الحالات.

## ما نُفذ

1. نموذج `AdminOperationsV2Model` typed يفصل ترتيب وتشريح مسارات التشغيل عن الواجهة.
2. ترتيب واضح: رحلات تحتاج تدخل أولًا، ثم مسارات المتابعة، ثم المسارات المستقرة.
3. فلاتر تشغيل فعلية: الكل، عاجل، متابعة، ومستقر؛ الأرقام بجانبها هي أعداد المسارات لا مجموع الكيانات.
4. فصل عداد الرحلات النشطة عن عداد الرحلات التي تحتاج تدخل، مع توجيه كل حالة إلى فلترها الصحيح.
5. زر «فتح الأولوية الآن» يفتح الوجهة الأعلى أولوية عبر عقد الوجهات المركزي.
6. حالات loading وsynced وpartial وstale وunavailable، مع إبقاء آخر snapshot ناجح ظاهرًا.
7. عرض المسارات والعدادات بحسب `AdminCapabilities` فقط.
8. حالات فارغة مفيدة لكل فلتر، ودعم السحب للتحديث وSemantics.

## حدود البيانات

يعيد overview عدادات مجمعة فقط. لذلك لا تعرض Operations V2 كيانات أو أعمار مهام أو SLA غير موجودة، ولا تجمع العدادات في إجمالي يوحي بأنها عناصر فريدة.

## بوابة Windows

إذا ظهر الخطأ `Unexpected lock protocol found in lock file`، أغلق Android Studio ثم شغّل أولًا:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\REPAIR_GRADLE_LOCK_WINDOWS.ps1
```

بعد اكتمال الإصلاح شغّل البوابة:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\PREINSTALL_GATE_WINDOWS.ps1
```

نسخة RC2 من البوابة لا تطبع PASS بعد فشل أي أمر Flutter، وتتحقق من وجود Profile APK فعليًا.

لا يعتمد الإصدار للإنتاج قبل نجاح البوابة واختبار `admin` و`support` على هاتف فعلي.
