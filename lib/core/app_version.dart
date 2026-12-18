// ══ app_version.dart — رقم الإصدار ══
// بيعمل إيه: الإصدار الحالي ورقم البناء، وبيتعرضوا في «عن التطبيق» وفي فحص وجود نسخة أحدث.
// أهم اللي جواه: appVersion وappBuildNumber وliveVersionUrl.
// تعدّل إيه فين: مع كل نشر: ارفع appVersion/appBuildNumber هنا وفي pubspec.yaml بنفس القيم، وحدّث liveVersionUrl لو مكان فحص النسخة اتغير.
// بيعتمد على: مستقل — بيستخدمه settings_page فقط.

// app_version.dart — إصدار التطبيق الحالي.
// تعديل 18/12/2026 (دفعة إصلاحات 1.4.6): رفع الإصدار إلى 1.4.6
// ورقم البناء إلى 22 بعد تصليح عيوب المراجعة وأخطاء الحاسبات.
// يُحدَّث مع كل نشر، ويُستخدم في بطاقة «عن التطبيق» وفي
// فحص التحديثات (مقارنة version.json الحي).
const String appVersion = '1.4.13';
const int appBuildNumber = 30;

/// رابط ملف الإصدار الحي على موقع التطبيق.
const String liveVersionUrl =
    'https://mahmoud7hany.github.io/kahraba-al-mabani/version.json';
