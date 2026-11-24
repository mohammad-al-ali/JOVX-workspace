# JOVX v0.16.79 — Performance Instrumentation

## الهدف
تحويل تشخيص البطء من التخمين إلى قياسات فعلية داخل التطبيق بدون إرسال بيانات خارج الجهاز.

## ما تم قياسه
- Startup milestones:
  - binding ready
  - runApp dispatch
  - first Flutter frame
  - controller boot completion
  - image-cache warmup
  - notifications initialization
- API/RPC/Auth latency عبر سجل الشبكة الموجود أصلًا.
- Frame timing:
  - average frame time
  - P95
  - worst frame
  - frames فوق 16.7ms / 32ms / 50ms
- Cache hit/miss/write/error:
  - Member cache
  - Catalog cache
  - Home SWR snapshots
  - Store memory/disk catalog cache
  - Persistent image disk cache
- Screen/navigation timing:
  - Home first frame
  - Home cache hydration
  - Partners first frame + initial data load
  - Store first frame + controller initialize
  - Bottom-tab switch latency
- Media image-download duration + bytes، بدون تخزين URL.

## الخصوصية
القياسات In-memory فقط ولا تُرفع إلى أي endpoint. لا يتم تسجيل Access Token أو Refresh Token أو PIN أو رقم العضو أو الهاتف أو العنوان أو URL الصورة.

## شاشة التشخيص
تم توسيع شاشة "تشخيص التطبيق" لتعرض:
- First Flutter frame
- Frame/jank summary
- API average / slow / failed requests
- Cache hit-rate
- Recent performance events
- Recent network requests
- تقرير قابل للنسخ بدون بيانات حساسة

## مبدأ التنفيذ
Instrumentation خفيف وغير معيق:
- لا توجد كتابة مستمرة على القرص.
- Frame callback يجمع Counters فقط ولا يعيد بناء الواجهة كل Frame.
- السجلات محدودة الحجم داخل الذاكرة.
- Image cache لا يسجل URL، فقط aggregate counters ومدة/حجم التنزيل.

## الإصدار
`0.16.79+1679`

## ملاحظة الاختبار
يلزم Flutter build حقيقي على Android ثم فتح شاشة التشخيص بعد:
1. Cold start.
2. فتح Home.
3. فتح Partners.
4. فتح Store.
5. التنقل عدة مرات بين التبويبات.
6. إغلاق التطبيق بالكامل وفتحه مرة ثانية لمقارنة Cache hit-rate وزمن الإقلاع.
