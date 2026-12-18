#!/usr/bin/env bash
# نشر «كهرباء المباني» على GitHub Pages (فرع gh-pages) — 19/12/2026
# الخطوات: بناء web بالمسار الصح ← نسخ ملف الـAPK جوه build/web (مهم: من غيره
# الرفع الجاي بيمسح لينك التحميل الدائم) ← نسخ البناء فوق فرع gh-pages ← commit ← push.
# الاستخدام:  bash tool/deploy_gh_pages.sh [مسار-ملف-الـAPK]
set -euo pipefail
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APK_SRC="${1:-$HOME/kahraba-keys/last-release-arm64.apk}"
BRANCH_WORK="${BRANCH_WORK:-/tmp/ghp}"
BASE_HREF="/kahraba-al-mabani/"

cd "$REPO_DIR"
flutter build web --release --base-href "$BASE_HREF"

# ترقيع الـservice worker: لازم بعد كل بناء وقبل الرفع، وإلا الأوفلاين
# بيتكسر على المسار الفرعي (شوف tool/patch_service_worker.py).
python3 "$REPO_DIR/tool/patch_service_worker.py" build/web/flutter_service_worker.js

# ١) الـAPK لازم يفضل جوه build/web باسم ثابت عشان اللينك مايتغيرش
if [ -f "$APK_SRC" ]; then
  cp "$APK_SRC" build/web/kahraba-al-mabani.apk
else
  echo "تحذير: مفيش APK في $APK_SRC — لينك التحميل مش هيتحدث"
fi

# ٢) فرع gh-pages في مجلد مؤقت
rm -rf "$BRANCH_WORK"
git clone -q --depth 1 -b gh-pages "$(git remote get-url origin)" "$BRANCH_WORK"
cp -r build/web/. "$BRANCH_WORK"/

# ٣) commit + push
cd "$BRANCH_WORK"
git add -A
git -c user.name="Instinct Agent" -c user.email="agent@instinct.com" \
    commit -q -m "نشر $(date +%F) — build web + APK"
git push origin gh-pages
echo "تم النشر: https://mahmoud7hany.github.io${BASE_HREF}"
