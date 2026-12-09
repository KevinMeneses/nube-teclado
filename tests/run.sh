#!/bin/zsh
# Prueba de punta a punta en un REAPER PROPIO (-newinst, con su propia configuracion en tests/out/res: el REAPER del
# usuario no se toca). Necesita la pantalla desbloqueada: REAPER de prueba pasa al frente unos 20 s y se le mandan
# teclas de verdad (solo si sigue al frente). Resultado en tests/out/log.txt.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"; OUT="$DIR/out"; RES="$OUT/res"; R="$HOME/Library/Application Support/REAPER"
JS="reaper_js_ReaScriptAPI64ARM.dylib"; [ "$(uname -m)" = arm64 ] || JS="reaper_js_ReaScriptAPI64.dylib"
mkdir -p "$OUT" "$RES/UserPlugins" "$RES/Effects/Nube Teclado prueba"
[ -f "$RES/UserPlugins/$JS" ] || curl -sfL -o "$RES/UserPlugins/$JS" \
  "https://github.com/juliansader/ReaExtensions/raw/master/js_ReaScriptAPI/v1.310/$JS"
cp "$DIR/midi_count.jsfx" "$RES/Effects/Nube Teclado prueba/"
cp "$R/reaper.ini" "$RES/reaper.ini"
for f in reaper-reginfo2.ini reaper-install-rev.txt; do [ -f "$R/$f" ] && cp "$R/$f" "$RES/"; done  # sin esto sale el aviso de licencia y se come las teclas
for t in keyseq click; do [ "$OUT/$t" -nt "$DIR/$t.swift" ] || swiftc -O "$DIR/$t.swift" -o "$OUT/$t"; done
rm -f "$OUT/ready" "$OUT/log.txt" "$OUT/switch"
until mkdir /tmp/nube-reaper.lock 2>/dev/null; do sleep 5; done
trap 'rmdir /tmp/nube-reaper.lock 2>/dev/null' EXIT
/Applications/REAPER.app/Contents/MacOS/REAPER -newinst -nosplash -cfgfile "$RES/reaper.ini" "$DIR/prueba.lua" >"$OUT/reaper.txt" 2>&1 & RP=$!
sleep 3
if grep -q "activating running instance" "$OUT/reaper.txt" || ! ps -p $RP >/dev/null; then echo "ABORTADO: no hay REAPER propio"; exit 3; fi
for i in $(seq 1 30); do [ -f "$OUT/ready" ] && break; sleep 1; done; sleep 2
"$OUT/click" $RP 1300 500; sleep 0.5          # clic en el arrange: el foco en la ventana principal, como al usarlo
"$OUT/keyseq" $RP 1; sleep 0.5; touch "$OUT/switch"; sleep 1; "$OUT/keyseq" $RP 2
for i in $(seq 1 25); do grep -q done "$OUT/log.txt" 2>/dev/null && break; sleep 1; done
ps -o command= -p $RP 2>/dev/null | grep -q "REAPER -newinst" && kill $RP
cat "$OUT/log.txt"; grep -q "TODO OK" "$OUT/log.txt"
