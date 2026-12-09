-- Prueba de punta a punta (la corre tests/run.sh en un REAPER propio): dos pistas con un contador de notas, prende
-- el teclado, run.sh aprieta Z X C, flecha derecha, Z, Cmd+Z; cambia al track B y aprieta X. Escribe log.txt.
local DIR = debug.getinfo(1, "S").source:sub(2):match("(.*)/")
local OUT = DIR.."/out"
local L = io.open(OUT.."/log.txt","w")
local function w(s) L:write(tostring(s).."\n"); L:flush() end
NUBE_TECLADO_TEST = true
local M = dofile(DIR.."/../Nube Teclado.lua")
w("set_action_options="..tostring(reaper.set_action_options ~= nil))
for i=0,1 do reaper.InsertTrackAtIndex(i, true); local tr = reaper.GetTrack(0,i)
  reaper.TrackFX_AddByName(tr, "Nube Teclado prueba: cuenta notas", false, -1)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECINPUT", i==0 and 0 or -1) end
local A, B = reaper.GetTrack(0,0), reaper.GetTrack(0,1)
reaper.SetOnlyTrackSelected(A)
reaper.gmem_attach("NubeTecladoPrueba"); for i=0,400 do reaper.gmem_write(i,0) end
local function info(tr) return string.format("in=%d arm=%d mon=%d", reaper.GetMediaTrackInfo_Value(tr,"I_RECINPUT"), reaper.GetMediaTrackInfo_Value(tr,"I_RECARM"), reaper.GetMediaTrackInfo_Value(tr,"I_RECMON")) end
w("A antes "..info(A).." | B antes "..info(B))
local A0, B0 = info(A), info(B)
M.start()
w("A prendido "..info(A).." ext="..select(2, reaper.GetProjExtState(0,"NubeTeclado","antes")))
local cur0 = reaper.GetCursorPosition()
local r = io.open(OUT.."/ready","w"); r:write("1"); r:close()
local t0 = reaper.time_precise(); local tl = t0; local switched
local function notes() local n = reaper.gmem_read(0); local t = {} for i=1,n do t[#t+1]=math.floor(reaper.gmem_read(10+i)) end return table.concat(t,","), reaper.gmem_read(2) end
local curN
local fails = 0
local function check(name, ok) w((ok and "ok    " or "FALLA ")..name); if not ok then fails = fails + 1 end end
local function loop()
  if not curN and reaper.gmem_read(0) >= 1 then curN = reaper.GetCursorPosition() end
  local now = reaper.time_precise(); M.step(tl, t0); tl = now
  if not switched and reaper.file_exists(OUT.."/switch") then
    switched = true; local s, offs = notes()
    check("Z X C, flecha derecha, Z y Cmd+Z: 60,62,64,72 (Cmd+Z no suena)", s == "60,62,64,72")
    check("cada nota se suelta", offs == 4)
    check("la flecha no mueve el cursor de REAPER", reaper.GetCursorPosition() == curN) w("antes de cambiar: notas="..s.." offs="..offs.." base="..M.base.." cursor movido="..tostring(reaper.GetCursorPosition()~=curN))
    reaper.SetOnlyTrackSelected(B) end
  if now - t0 < 14 then reaper.defer(loop) else
    local s, offs = notes(); w("final: notas="..s.." offs="..offs)
    check("el track B toca la X con la octava subida (74)", s == "60,62,64,72,74" and offs == 5)
    check("el track A vuelve a como estaba al cambiar", info(A) == A0)
    check("el track B queda preparado", info(B) == string.format("in=%d arm=1 mon=1", M.VKB_INPUT))
    w("A tras cambiar "..info(A).." | B "..info(B))
    M.stop(); w("A fin "..info(A).." | B fin "..info(B).." ext='"..select(2, reaper.GetProjExtState(0,"NubeTeclado","antes")).."'")
    check("al apagar B vuelve a como estaba", info(B) == B0)
    check("no queda nada guardado en el proyecto", select(2, reaper.GetProjExtState(0,"NubeTeclado","antes")) == "")
    w(fails == 0 and "TODO OK" or (fails.." FALLAS")); w("done"); L:close() end
end
loop()
