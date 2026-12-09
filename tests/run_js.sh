#!/bin/zsh
# Prueba la primera vez sin js_ReaScriptAPI en un REAPER PROPIO con configuracion propia (tests/out/res_js_*).
# Uso: run_js.sh bajar | reapack     (reapack baja ReaPack a esa configuracion; saca tests/out/reapack.png)
set -e
MODO=$1; DIR="$(cd "$(dirname "$0")" && pwd)"; OUT="$DIR/out"; RES="$OUT/res_js_$MODO"; R="$HOME/Library/Application Support/REAPER"
rm -rf "$RES"; mkdir -p "$RES/UserPlugins"; cp "$R/reaper.ini" "$RES/"
for f in reaper-reginfo2.ini reaper-install-rev.txt; do [ -f "$R/$f" ] && cp "$R/$f" "$RES/"; done
if [ "$MODO" = reapack ]; then
  RP_URL=$(gh api repos/cfillion/reapack/releases/latest --jq '.assets[] | select(.name|test("arm64.dylib$")) | .browser_download_url')
  curl -sfL -o "$RES/UserPlugins/$(basename $RP_URL)" "$RP_URL"
fi
echo $MODO > "$OUT/modo"; rm -f "$OUT/ready" "$OUT/log_js.txt"
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/nube-reaper.lock 2>/dev/null' EXIT
/Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash -cfgfile "$RES/reaper.ini" "$DIR/prueba_js.lua" >"$OUT/reaper.txt" 2>&1 & RP=$!
sleep 3
if grep -q "activating running instance" "$OUT/reaper.txt" || ! ps -p $RP >/dev/null; then echo "ABORTADO: no hay REAPER propio"; exit 3; fi
for i in $(seq 1 60); do grep -q done "$OUT/log_js.txt" 2>/dev/null && break; sleep 1; done
[ "$MODO" = reapack ] && { sleep 3; screencapture -x "$OUT/reapack.png" || true; }
ps -o command= -p $RP 2>/dev/null | grep -q "REAPER -newinst" && kill $RP
cat "$OUT/log_js.txt"; grep -q "TODO OK" "$OUT/log_js.txt"
