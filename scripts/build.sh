#!/usr/bin/env bash
# Builds the daftarak-eg.com copy from the daftarak-eg.github.io repo.
#   bash scripts/build.sh <path-to-daftarak-eg.github.io checkout> <out-dir> [dir with tutorial *.mp4]
# app/ and daftarak/ are copied byte for byte (the app checks its own signature,
# and update bundles are signed). Only the public pages get the new address.
set -euo pipefail
SRC="${1:?source dir}"; OUT="${2:?out dir}"; VID="${3:-}"; DOMAIN="daftarak-eg.com"
rm -rf "$OUT"; mkdir -p "$OUT"
(cd "$SRC" && tar --exclude=.git --exclude=.github -cf - .) | (cd "$OUT" && tar -xf -)
for f in index.html terms.html store/index.html; do
  [ -f "$OUT/$f" ] || continue
  sed -i -e "s#daftarak-eg\.github\.io#$DOMAIN#g" "$OUT/$f"
done
# Desktop download: serve the latest GitHub release file from the domain itself,
# so visitors never see GitHub. The download attribute keeps it a download (not opened in the tab).
curl -fsSL --retry 3 -o "$OUT/Daftarak.html" \
  "https://github.com/minaisaac129-lgtm/daftarak/releases/latest/download/Daftarak.html"
grep -q 'daftarak' "$OUT/Daftarak.html"
sed -i -e "s#https://github.com/minaisaac129-lgtm/daftarak/releases/latest/download/Daftarak.html#https://$DOMAIN/Daftarak.html#g" \
       -e 's#id="msh-pc" href="\#"#id="msh-pc" href="\#" download="Daftarak.html"#' "$OUT/index.html"
echo "$DOMAIN" > "$OUT/CNAME"
# Search engines: only the public pages; the app and update files stay out of results
printf 'User-agent: *\nDisallow: /app/\nDisallow: /daftarak/\nDisallow: /store/\nSitemap: https://%s/sitemap.xml\n' "$DOMAIN" > "$OUT/robots.txt"
printf '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n<url><loc>https://%s/</loc></url>\n<url><loc>https://%s/terms.html</loc></url>\n</urlset>\n' "$DOMAIN" "$DOMAIN" > "$OUT/sitemap.xml"
# Safety: app/ and daftarak/ must be identical to the source
diff -r "$SRC/app" "$OUT/app" && diff -r "$SRC/daftarak" "$OUT/daftarak"
# Tutorial videos (from the daftarak repo) served at https://daftarak-eg.com/daftarak/N-name.mp4
if [ -n "$VID" ]; then
  n=$(find "$VID" -maxdepth 1 -name '*.mp4' | wc -l); [ "$n" -ge 16 ]
  cp "$VID"/*.mp4 "$OUT/daftarak/"
fi
echo "built $OUT"
