#!/usr/bin/env python3
"""استبدال معالج fetch في flutter_service_worker.js (19/12/2026 — عيب 3).

المولَّد من Flutter بيفترض إن التطبيق على جذر الدومين: مفاتيح RESOURCES
نسبة لجذر التطبيق، لكن الطلب بيتقارن بمفتاح نسبة لجذر الدومين — على
/ kahraba-al-mabani/ كل المفاتيح بتفشل فكل الطلبات بتخرج للشبكة، وإعادة
التحميل أوفلاين بتطلع ERR_INTERNET_DISCONNECTED.

الحل: معالج fetch بسيط وصريح — كاش أولاً (بتجاهل ?v=)، ولو مش موجود
نجيب من الشبكة ونحفظه، ولو الشبكة وقعت والطلب تنقّل نرجّع index.html.

كمان بنخزّن كل ملفات التطبيق وقت التثبيت (CORE = كل RESOURCES) عشان
أول زيارة تكفي للأوفلاين.

يُشغَّل بعد flutter build web وقبل الرفع — وبيشتغل تلقائيًا من
tool/deploy_gh_pages.sh.
"""
import re
import sys

path = sys.argv[1] if len(sys.argv) > 1 else 'build/web/flutter_service_worker.js'
src = open(path, encoding='utf-8').read()

MARK = 'offline-fetch-handler-v2'
if MARK in src:
    print('already patched')
    sys.exit(0)

# 1) خزّن كل الملفات وقت التثبيت.
m = re.search(r'const CORE = \[.*?\];', src, re.S)
assert m, 'CORE مش موجود — Flutter غيّر شكل الـworker'
src = (src[:m.start()]
       + '// offline-fetch-handler-v2: كل ملفات التطبيق تتخزن وقت التثبيت\n'
       + 'const CORE = Object.keys(RESOURCES).filter(function (k) {\n'
       + "  return k && k.charAt(0) !== '/';\n"
       + '});'
       + src[m.end():])

# 1b) تثبيت متسامح: كل ملف لوحده، والفشل مايوقفش التثبيت (كان "/" بيرجع
# 404 على GitHub Pages فيفشل addAll كله والـworker ما بيتفعّلش).
_install_old = '''self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});'''
_install_new = '''self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil((async () => {
    const cache = await caches.open(TEMP);
    await Promise.all(CORE.map(async (value) => {
      try {
        const res = await fetch(new Request(value, {'cache': 'reload'}));
        if (res && res.ok) await cache.put(value, res);
      } catch (e) { /* نتجاهل: الملف هيتجاب من الشبكة وقت الاستخدام */ }
    }));
  })());
});'''
if _install_old in src:
    src = src.replace(_install_old, _install_new, 1)

# 2) استبدل معالج fetch بالكامل.
start = src.index('self.addEventListener("fetch"')
end = src.index('self.addEventListener(\'message\'') if "self.addEventListener('message'" in src else src.index('self.addEventListener("message"')
handler = '''// offline-fetch-handler-v2: كاش أولاً لكل طلب من نفس الأصل، ولو مش موجود
// نجيبه من الشبكة ونحفظه، ولو الشبكة وقعت والطلب تنقّل نرجّع index.html.
self.addEventListener("fetch", (event) => {
  const req = event.request;
  if (req.method !== 'GET') return;
  const url = new URL(req.url);
  if (url.origin !== self.location.origin) return;
  event.respondWith((async () => {
    const cache = await caches.open(CACHE_NAME);
    const cached = await cache.match(req, {ignoreSearch: true});
    if (cached) return cached;
    try {
      const fresh = await fetch(req);
      if (fresh && fresh.ok && !url.pathname.endsWith('/')) {
        await cache.put(req, fresh.clone());
      }
      return fresh;
    } catch (err) {
      if (req.mode === 'navigate') {
        const idx = await cache.match('index.html', {ignoreSearch: true});
        if (idx) return idx;
      }
      throw err;
    }
  })());
});
'''
src = src[:start] + handler + src[end:]
open(path, 'w', encoding='utf-8').write(src)
print('patched', path)
