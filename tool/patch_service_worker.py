#!/usr/bin/env python3
"""ترقيع الـservice worker بعد بناء الويب (19/12/2026 — عيب 3).

المشكلة: Flutter بيولّد flutter_service_worker.js بيفترض إن التطبيق على جذر
الدومين. لما التطبيق على /kahraba-al-mabani/، طلب التنقّل (navigation) بيبقى
مفتاحه "kahraba-al-mabani/" وده مش موجود في RESOURCES، فالـworker بيسيب الطلب
للشبكة — ومع قطع النت بيطلع ERR_INTERNET_DISCONNECTED.

الحل: بنحقن معالج تنقّل قبل فحص RESOURCES: بيجرّب الشبكة الأول، ولو فشلت
بيرجّع index.html من الكاش. النتيجة: إعادة تحميل الصفحة أوفلاين بتفتح التطبيق.
"""
import re
import sys

path = sys.argv[1] if len(sys.argv) > 1 else 'build/web/flutter_service_worker.js'
src = open(path, encoding='utf-8').read()

MARK = '/* offline-navigation-patch */'
if MARK in src:
    print('already patched')
    sys.exit(0)

anchor = """  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }"""
assert anchor in src, 'anchor not found — Flutter غيّر شكل الـworker'

patch = """  // offline-navigation-patch (1/2): مفتاح المورد بيتحسب نسبة لجذر الدومين،
  // لكن RESOURCES مفاتيحها نسبة لجذر التطبيق. لو التطبيق على /kahraba-al-mabani/
  // كل المفاتيح بتفشل والـworker بيسيب كل الطلبات للشبكة. بنشيل بادئة النطاق.
  var scopePath = new URL(self.registration.scope).pathname;
  if (scopePath !== '/' && key.indexOf(scopePath) === 0) {
    key = key.substring(scopePath.length);
  }
  // offline-navigation-patch (2/2): طلبات التنقّل (فتح صفحة/إعادة تحميل) بتتخدم
  // من الكاش لو الشبكة وقعت — مهما كان مسار التطبيق (مش الجذر بس).
  var isNavigation = event.request.mode === 'navigate' ||
      key == '' || key == '/' || key.endsWith('/') || key == 'index.html';
  if (isNavigation) {
    event.respondWith((async () => {
      var cache = await caches.open(CACHE_NAME);
      try {
        var fresh = await fetch(event.request);
        if (fresh && fresh.ok) {
          await cache.put('index.html', fresh.clone());
        }
        return fresh;
      } catch (err) {
        var cached = await cache.match('index.html');
        if (cached) return cached;
        throw err;
      }
    })());
    return;
  }
""" + anchor

src = src.replace(anchor, patch, 1)

# (4/4) المطابقة في الكاش بتتجاهل الـquery (?v=build) — الطلبات بتيجي
# بالـquery والكاش متخزّن من غيره.
src = src.replace(
    'return cache.match(event.request).then((response) => {',
    'return cache.match(event.request, {ignoreSearch: true}).then((response) => {', 1)

# (3/3) خزّن كل ملفات التطبيق وقت التثبيت — كده أول زيارة كفاية للأوفلاين،
# من غير ما نعتمد على إن كل طلب يعدي على الـworker في الزيارة الأولى.
import re as _re
_m = _re.search(r'const CORE = \[.*?\];', src, _re.S)
if _m and 'Object.keys(RESOURCES)' not in src:
    src = (src[:_m.start()]
           + '// offline-navigation-patch (3/3): كل ملفات التطبيق تتخزن وقت التثبيت\n'
           + 'const CORE = Object.keys(RESOURCES);'
           + src[_m.end():])
open(path, 'w', encoding='utf-8').write(src)
print('patched', path)
