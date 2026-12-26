#!/usr/bin/env bash
# نشر نسخة جديدة على جيت هب.
# البوابة: ما ينفعش تنشر قبل ما الحسابات تتمسح والموسم يتصفّر (قاعدة محمد، ٢٦ ديسمبر ٢٠٢٦).
#   الاستخدام: ACCOUNTS_WIPED=1 tools/release.sh v1.9.6 /downloads/egypt-league-1.9.6.apk "عنوان"
set -euo pipefail

tag="${1:?tag مطلوب}"
apk="${2:?مسار الـAPK مطلوب}"
title="${3:-$tag}"

if [[ "${ACCOUNTS_WIPED:-}" != "1" ]]; then
  cat >&2 <<'MSG'
مرفوض: البناء مش جاهز للتسليم.
امسح كل حسابات Firebase Authentication، وصفّر بيانات الموسم في Firestore لبداية فترة الإعداد،
وبعدها شغّل تاني بـ ACCOUNTS_WIPED=1. (docs/build-checklist.md — خطوة ٤)
MSG
  exit 1
fi

echo "الحجم: $(stat -c%s "$apk") بايت"
gh release create "$tag" "$apk" --title "$title" --notes "بناء نظيف: حسابات ممسوحة وموسم متصفّر."
