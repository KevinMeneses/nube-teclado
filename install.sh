#!/bin/zsh
# Instala Nube Teclado en REAPER (macOS): enlaza la accion en Scripts/Nube Teclado y, si falta, baja la extension
# js_ReaScriptAPI (v1.310, de github.com/juliansader/ReaExtensions) a UserPlugins. La extension carga al reiniciar
# REAPER. Con ReaPack no hace falta: instala js_ReaScriptAPI y Nube Teclado desde ahi.
set -e
RES="$HOME/Library/Application Support/REAPER"
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR"
if git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1; then
  MAIN="$(dirname "$(git -C "$DIR" rev-parse --path-format=absolute --git-common-dir)")"
  if [ "$MAIN" != "$DIR" ] && [ -f "$MAIN/Nube Teclado.lua" ]; then echo "Esto es un worktree: enlazo al checkout principal."; SRC="$MAIN"; fi
fi
mkdir -p "$RES/Scripts/Nube Teclado" "$RES/UserPlugins"
ln -sf "$SRC/Nube Teclado.lua" "$RES/Scripts/Nube Teclado/Nube Teclado.lua"
[ -f "$RES/Scripts/Nube Teclado/Nube Teclado.lua" ] || { echo "ERROR: el enlace no llega al script"; exit 1; }
if [ -n "$(find "$RES/UserPlugins" -name "reaper_js_ReaScriptAPI*" 2>/dev/null)" ]; then
  echo "js_ReaScriptAPI ya esta instalada."
else
  if [ "$(uname -m)" = arm64 ]; then JS=reaper_js_ReaScriptAPI64ARM.dylib; SUM=484765a944ee7fe39b71db1a16b3ec8e6311c1d8f93d141720942762b4679d70
  else JS=reaper_js_ReaScriptAPI64.dylib; SUM=""; fi
  TMP="$(mktemp -d)"
  curl -sfL -o "$TMP/$JS" "https://github.com/juliansader/ReaExtensions/raw/master/js_ReaScriptAPI/v1.310/$JS"
  if [ -n "$SUM" ] && [ "$(shasum -a 256 "$TMP/$JS" | cut -d' ' -f1)" != "$SUM" ]; then echo "ERROR: la descarga no coincide"; exit 1; fi
  mv "$TMP/$JS" "$RES/UserPlugins/$JS"; rmdir "$TMP"
  echo "js_ReaScriptAPI instalada en UserPlugins: REINICIA REAPER para que cargue."
fi
echo "La accion (una sola vez): Acciones > Mostrar lista > Nueva accion > Cargar ReaScript >"
echo "  $RES/Scripts/Nube Teclado/Nube Teclado.lua"
echo "y ponle un atajo (p. ej. Ctrl+K) con \"Agregar...\" en la lista de acciones."
