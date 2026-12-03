#!/usr/bin/env bash
# One command for every Google Play asset:
#   1. brand: icon (512 / 1024), adaptive + themed icon layers, feature graphic
#   2. launcher icons for Android (mipmap-*, drawable-*) and iOS (AppIcon)
#   3. phone screenshots from the app's real screens
#   4. privacy policy / terms HTML
#   5. checks against Play's limits + store/approved-hai-play-assets.zip
#
#   tool/store/build_store.sh             # everything
#   tool/store/build_store.sh --no-icons  # skip step 2 (leave launcher icons alone)
#   STORE_SHOT=03 tool/store/build_store.sh   # re-render one screenshot only
set -euo pipefail
cd "$(dirname "$0")/../.."

icons=1
for a in "$@"; do [[ "$a" == "--no-icons" ]] && icons=0; done

echo "==> Brand assets"
flutter test tool/store/render_brand_assets_test.dart

if [[ $icons == 1 ]]; then
  echo "==> Launcher icons"
  dart run flutter_launcher_icons
fi

echo "==> Screenshots (real screens)"
flutter test tool/store/render_screenshots_test.dart

echo "==> Policy pages"
python3 tool/store/md_to_html.py store/privacy-policy.md store/privacy-policy.html
python3 tool/store/md_to_html.py store/terms.md store/terms.html
mkdir -p store/site
cp store/privacy-policy.html store/terms.html store/site/
python3 tool/store/md_to_html.py tool/store/site_index.md store/site/index.html

echo "==> Verify + zip"
python3 tool/store/verify_and_zip.py
