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
# Desktop download: the published, signed app file, served from the domain itself so visitors never see GitHub.
# Source order: 1) daftarak/Daftarak.html in the site repo (pushed with each release, same push that rebuilds the site),
# 2) Daftarak.html on the main branch of minaisaac129-lgtm/daftarak, 3) the latest GitHub release (old way).
# A source is used only if it is the version in daftarak/version.json (its code equals that version's signed bundle).
dl_ok() {  # $1 = candidate file
  [ -s "$1" ] && [ "$(wc -c < "$1")" -gt 500000 ] && grep -q 'id="df-js"' "$1" && grep -q 'daftarak' "$1" || return 1
  command -v python3 >/dev/null || return 0
  python3 - "$1" "$SRC/daftarak" 2>/dev/null <<'PY'
import json, re, sys, os
f, d = sys.argv[1], sys.argv[2]
v = json.load(open(os.path.join(d, "version.json"), encoding="utf8"))["version"]
b = json.load(open(os.path.join(d, "bundle-%s.json" % v), encoding="utf8"))
h = open(f, encoding="utf8").read()
js = re.search(r'<script type="text/plain" id="df-js">(.*?)</script>', h, re.S)
sys.exit(0 if js and js.group(1) == b["js"] else 1)
PY
}
DL=""; TMPD="$(mktemp -d)"
if dl_ok "$SRC/daftarak/Daftarak.html"; then DL="$SRC/daftarak/Daftarak.html"; echo "desktop file: site repo"
elif git clone -q --depth 1 --filter=blob:none --no-checkout https://github.com/minaisaac129-lgtm/daftarak "$TMPD/d" 2>/dev/null \
  && git -C "$TMPD/d" sparse-checkout set --no-cone /Daftarak.html && git -C "$TMPD/d" checkout -q && dl_ok "$TMPD/d/Daftarak.html"; then
  DL="$TMPD/d/Daftarak.html"; echo "desktop file: daftarak main"
elif curl -fsSL --retry 3 -o "$TMPD/r.html" "https://github.com/minaisaac129-lgtm/daftarak/releases/latest/download/Daftarak.html" && grep -q 'daftarak' "$TMPD/r.html"; then
  DL="$TMPD/r.html"; echo "desktop file: latest GitHub release (fallback)"
fi
[ -n "$DL" ]; cp "$DL" "$OUT/Daftarak.html"; rm -rf "$TMPD"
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
