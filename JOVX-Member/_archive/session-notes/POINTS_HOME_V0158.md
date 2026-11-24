# JOVX Member v0.15.8 — Points-Centered Home

- نقاط JOVX أصبحت العنصر الرئيسي في Home قبل بطاقة التوفير.
- Home يقرأ محفظة member-points الحقيقية ويعرض الرصيد وقيمته بالليرة.
- عداد نقاط متحرك + Progress نحو أقرب مكافأة متاحة، أو milestone تالي عند عدم وجود مكافأة أعلى.
- مطالبة daily login من السيرفر عبر claim_daily؛ idempotent من جهة Backend.
- عند اكتشاف زيادة مؤكدة في رصيد العضو يظهر +X نقطة في Home وSnackBar.
- قسم "اكسب نقاط" يقرأ مفاتيح Points Economy الفعلية: الشركاء / المتجر / الدخول اليومي.
- عند تعطيل مصدر نقاط من الإدارة لا يظهر كطريقة كسب في Home.
- لا توجد Missions وهمية في هذه النسخة؛ تحتاج Mission Engine مستقل.
- Flutter CLI غير متوفر في بيئة البناء الحالية؛ النسخة Candidate وليست Official.
