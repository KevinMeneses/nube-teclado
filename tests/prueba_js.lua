-- Prueba de la primera vez sin js_ReaScriptAPI (la corre run_js.sh en un REAPER propio sin la extension).
-- MODO=bajar: sin ReaPack, contesta "si" y revisa que el archivo quede en UserPlugins con su tamano.
-- MODO=reapack: con ReaPack, revisa que se abra su buscador (run_js.sh saca una captura).
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*)/")
local OUT = DIR.."/out"
local L = io.open(OUT.."/log_js.txt","w")
local function w(s) L:write(tostring(s).."\n"); L:flush() end
local fails = 0
local function check(name, ok) w((ok and "ok    " or "FALLA ")..name); if not ok then fails = fails + 1 end end
local modo = io.open(OUT.."/modo"):read("l")
NUBE_TECLADO_TEST = true
local M = dofile(DIR.."/../Nube Teclado.lua")
local msgs = {}
M.mb = function(msg, title, kind) msgs[#msgs+1] = msg; w("aviso ["..kind.."]: "..msg:gsub("\n", " ")); return kind == 4 and 6 or 1 end
check("sin la extension", reaper.JS_VKeys_GetState == nil)
check("mapa de sistemas", M.js_file("macOS-arm64")[1]:find("ARM") and M.js_file("OSX64")[1]:find("64.dylib")
  and M.js_file("Win64")[1]:find("64.dll") and M.js_file("Win32")[1]:find("32.dll")
  and M.js_file("Linux-x86_64")[1]:find("%.so") and M.js_file("Linux-aarch64") == nil)
local started = M.start()
check("no prende sin la extension", started == false)
if modo == "bajar" then
  check("sin ReaPack", reaper.ReaPack_BrowsePackages == nil)
  local js = M.js_file()
  local f = io.open(reaper.GetResourcePath().."/UserPlugins/"..js[1], "rb")
  local n = f and f:seek("end"); if f then f:close() end
  check("la extension quedo en UserPlugins con su tamano ("..tostring(n)..")", n == js[2])
  check("no queda el archivo a medias", io.open(reaper.GetResourcePath().."/UserPlugins/"..js[1]..".bajando") == nil)
  check("pregunta y despues pide reiniciar", #msgs == 2 and msgs[2]:find("Reinicia"))
else
  check("con ReaPack", reaper.ReaPack_BrowsePackages ~= nil)
  check("un aviso antes de abrir ReaPack", #msgs == 1 and msgs[1]:find("ReaPack"))
end
w(fails == 0 and "TODO OK" or (fails.." FALLAS")); w("done"); L:close()
local r = io.open(OUT.."/ready","w"); r:write("1"); r:close()
