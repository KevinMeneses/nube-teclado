-- @description Nube Teclado: tocar el track seleccionado con el teclado de la Mac (sin ventana)
-- @version 1.0.1
-- @author Kev Meneses
-- @about
--   Prende y apaga un teclado MIDI invisible: con un track seleccionado, el teclado de la computadora toca su
--   instrumento sin abrir el Virtual MIDI Keyboard. Correr la accion otra vez (con el atajo que le pongas, p. ej.
--   Ctrl+K) lo apaga y deja el track como estaba. Necesita la extension js_ReaScriptAPI: si falta, la primera vez
--   abre ReaPack en ella o la baja de GitHub (pregunta antes) y pide reiniciar REAPER.
--
-- Teclas (mismo dibujo que el Virtual MIDI Keyboard de REAPER):
--   fila de abajo  Z S X D C V G B H N J M , L . ; /   = Do .. Mi (octava base)
--   fila de arriba Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P [ = ]  = una octava mas arriba
--   flechas izquierda / derecha = bajar / subir octava; arriba / abajo = mas / menos fuerza (velocity)
-- Mientras esta prendido esas teclas no llegan a REAPER (no cortan items ni mueven el cursor). El resto si: el atajo
-- para apagarlo, la barra espaciadora (play), Cmd+S, etc. Solo toca con REAPER al frente.
-- Al prender, el track seleccionado queda con entrada = Virtual MIDI keyboard (todos los canales), armado y con
-- monitoreo; si cambias de track sigue al nuevo y devuelve el anterior. Al apagar todo vuelve a como estaba.
-- Parte de los Nube plugins (https://github.com/KevinMeneses/nube-teclado). GPL-3.0-or-later.

local M = {}
M.VKB_INPUT = 4096 + (62 << 5)  -- MIDI, dispositivo 62 = Virtual MIDI keyboard, todos los canales
M.EXT = "NubeTeclado"

-- tecla virtual (codigos de Windows, los que usa js_ReaScriptAPI tambien en Mac) -> semitonos desde el Do base
local function ch(c) return string.byte(c) end
M.KEYS = {
  [ch"Z"] = 0, [ch"S"] = 1, [ch"X"] = 2, [ch"D"] = 3, [ch"C"] = 4, [ch"V"] = 5, [ch"G"] = 6, [ch"B"] = 7,
  [ch"H"] = 8, [ch"N"] = 9, [ch"J"] = 10, [ch"M"] = 11, [0xBC] = 12, [ch"L"] = 13, [0xBE] = 14, [0xBA] = 15,
  [0xBF] = 16,
  [ch"Q"] = 12, [ch"2"] = 13, [ch"W"] = 14, [ch"3"] = 15, [ch"E"] = 16, [ch"R"] = 17, [ch"5"] = 18, [ch"T"] = 19,
  [ch"6"] = 20, [ch"Y"] = 21, [ch"7"] = 22, [ch"U"] = 23, [ch"I"] = 24, [ch"9"] = 25, [ch"O"] = 26, [ch"0"] = 27,
  [ch"P"] = 28, [0xDB] = 29, [0xBB] = 30, [0xDD] = 31,
}
M.LEFT, M.UP, M.RIGHT, M.DOWN = 0x25, 0x26, 0x27, 0x28
M.MODS = { 0x10, 0x11, 0x12, 0x5B }  -- shift, ctrl (Cmd en Mac), alt (Option), win (Control en Mac)

M.base = 60       -- Z = Do 4 (nota 60), como el Virtual MIDI Keyboard
M.vel = 100
M.held = {}       -- tecla -> nota que sono (para soltar la misma aunque cambie la octava)
M.track = nil     -- track preparado y lo que tenia antes
M.saved = nil

local function intercept(on)
  local v = on and 1 or -1
  for k in pairs(M.KEYS) do reaper.JS_VKeys_Intercept(k, v) end
  for _, k in ipairs({ M.LEFT, M.UP, M.RIGHT, M.DOWN }) do reaper.JS_VKeys_Intercept(k, v) end
end

local function tip(s)
  local x, y = reaper.GetMousePosition()
  reaper.TrackCtl_SetToolTip(s, x + 16, y + 16, true)
end

local function note_name(n)
  local names = { "Do", "Do#", "Re", "Re#", "Mi", "Fa", "Fa#", "Sol", "Sol#", "La", "La#", "Si" }
  return names[n % 12 + 1] .. (n // 12 - 1)
end

function M.all_off()
  for k, n in pairs(M.held) do reaper.StuffMIDIMessage(0, 0x80, n, 0); M.held[k] = nil end
end

-- lo que tenia el track antes de prenderlo se guarda tambien en el proyecto: si REAPER se cierra con el teclado
-- prendido, la proxima vez se devuelve solo
local function save_ext(tr, s)
  local v = s and string.format("%s|%d|%d|%d", reaper.GetTrackGUID(tr), s.input, s.arm, s.mon) or ""
  reaper.SetProjExtState(0, M.EXT, "antes", v)
end

function M.release(tr, s)
  if not (tr and s and reaper.ValidatePtr(tr, "MediaTrack*")) then return end
  reaper.SetMediaTrackInfo_Value(tr, "I_RECINPUT", s.input)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECMON", s.mon)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", s.arm)
end

function M.restore_leftover()
  local ok, v = reaper.GetProjExtState(0, M.EXT, "antes")
  if ok == 0 or v == "" then return end
  local guid, input, arm, mon = v:match("^(.-)|(-?%d+)|(-?%d+)|(-?%d+)$")
  for i = 0, reaper.CountTracks(0) - 1 do
    local tr = reaper.GetTrack(0, i)
    if guid and reaper.GetTrackGUID(tr) == guid then
      M.release(tr, { input = tonumber(input), arm = tonumber(arm), mon = tonumber(mon) })
    end
  end
  save_ext(nil, nil)
end

function M.take(tr)
  M.all_off()
  if M.track then M.release(M.track, M.saved) end
  M.track, M.saved = tr, nil
  if not tr then save_ext(nil, nil); return end
  M.saved = {
    input = reaper.GetMediaTrackInfo_Value(tr, "I_RECINPUT"),
    arm = reaper.GetMediaTrackInfo_Value(tr, "I_RECARM"),
    mon = reaper.GetMediaTrackInfo_Value(tr, "I_RECMON"),
  }
  save_ext(tr, M.saved)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECINPUT", M.VKB_INPUT)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECMON", 1)
  reaper.SetMediaTrackInfo_Value(tr, "I_RECARM", 1)
end

-- un ciclo: notas que se apretaron / soltaron desde el ciclo anterior
function M.step(t_last, t_start)
  local fg = reaper.JS_Window_GetForeground()
  local tr = reaper.GetSelectedTrack(0, 0)
  if tr ~= M.track then M.take(tr) end
  if not fg or not M.track then M.all_off(); return end          -- otra app al frente o ningun track: nada suena
  local state = reaper.JS_VKeys_GetState(t_start)
  local down = reaper.JS_VKeys_GetDown(t_last)
  -- con un modificador apretado no toca (Cmd+Z, Option+...): las teclas igual no llegan a REAPER, pero no suenan
  if reaper.JS_Mouse_GetState(4 | 8 | 16 | 32) ~= 0 then return end
  for _, k in ipairs(M.MODS) do if state:byte(k) ~= 0 then return end end
  for k, semi in pairs(M.KEYS) do
    local pressed = down:byte(k) ~= 0
    local is_down = state:byte(k) ~= 0
    if pressed and not M.held[k] then
      local n = math.max(0, math.min(127, M.base + semi))
      reaper.StuffMIDIMessage(0, 0x90, n, M.vel)
      M.held[k] = n
    end
    if M.held[k] and not is_down then
      reaper.StuffMIDIMessage(0, 0x80, M.held[k], 0)
      M.held[k] = nil
    end
  end
  local moved
  if down:byte(M.LEFT) ~= 0 and M.base >= 12 then M.base = M.base - 12; moved = true end
  if down:byte(M.RIGHT) ~= 0 and M.base <= 96 then M.base = M.base + 12; moved = true end
  if down:byte(M.UP) ~= 0 then M.vel = math.min(127, M.vel + 10); moved = true end
  if down:byte(M.DOWN) ~= 0 then M.vel = math.max(10, M.vel - 10); moved = true end
  if moved then tip(string.format("Nube Teclado: Z = %s, fuerza %d", note_name(M.base), M.vel)) end
end

-- js_ReaScriptAPI: ReaPack no maneja dependencias y meter el archivo en este paquete choca con quien ya la tiene
-- (ReaPack no deja que dos paquetes instalen el mismo archivo). Por eso se consigue al prender por primera vez:
-- con ReaPack se abre su buscador en js_ReaScriptAPI (repositorio ReaTeam Extensions, viene de fabrica); sin
-- ReaPack se baja de GitHub a UserPlugins (version fija, se revisa el tamano). Las dos piden reiniciar REAPER.
M.JS_URL = "https://github.com/juliansader/ReaExtensions/raw/master/js_ReaScriptAPI/v1.310/"
M.JS_FILES = {  -- GetOS() -> archivo y tamano en bytes
  mac_arm = { "reaper_js_ReaScriptAPI64ARM.dylib", 1932990 },
  mac = { "reaper_js_ReaScriptAPI64.dylib", 2006768 },
  win64 = { "reaper_js_ReaScriptAPI64.dll", 1003520 },
  win32 = { "reaper_js_ReaScriptAPI32.dll", 835584 },
  linux = { "reaper_js_ReaScriptAPI64.so", 2675448 },
}
M.mb = reaper.MB  -- las pruebas lo cambian para no quedar esperando un clic

function M.js_file(os_name)
  local o = os_name or reaper.GetOS()
  if o:find("^mac") or o:find("^OSX") then return o:find("arm") and M.JS_FILES.mac_arm or M.JS_FILES.mac end
  if o:find("^Win") then return o:find("64") and M.JS_FILES.win64 or M.JS_FILES.win32 end
  if o:find("Linux") and o:find("x86_64") then return M.JS_FILES.linux end
end

local function file_size(path)
  local f = io.open(path, "rb"); if not f then return nil end
  local n = f:seek("end"); f:close(); return n
end

-- baja la extension a UserPlugins; devuelve true o nil y el motivo
function M.download_js(dir)
  local js = M.js_file(); if not js then return nil, "no hay version de js_ReaScriptAPI para " .. reaper.GetOS() end
  dir = dir or (reaper.GetResourcePath() .. "/UserPlugins")
  reaper.RecursiveCreateDirectory(dir, 0)
  local dest = dir .. "/" .. js[1]
  local tmp = dest .. ".bajando"
  os.remove(tmp)
  local cmd
  if reaper.GetOS():find("^Win") then
    cmd = string.format('curl.exe -sfL -o "%s" "%s%s"', tmp, M.JS_URL, js[1])  -- curl viene con Windows 10 y 11
  else
    cmd = string.format("/usr/bin/curl -sfL -o '%s' '%s%s'", tmp, M.JS_URL, js[1])
  end
  reaper.ExecProcess(cmd, 120000)
  if file_size(tmp) ~= js[2] then
    os.remove(tmp); return nil, "la descarga no llego completa (sin internet o GitHub no respondio)"
  end
  os.remove(dest)
  if not os.rename(tmp, dest) then os.remove(tmp); return nil, "no se pudo escribir en " .. dir end
  return true
end

function M.get_js()
  local T = "Nube Teclado"
  if reaper.ReaPack_BrowsePackages then
    if M.mb("Nube Teclado necesita la extensión gratis js_ReaScriptAPI (una sola vez).\n\n"
        .. "Ahora se abre ReaPack con ella: haz clic derecho en js_ReaScriptAPI > Instalar, luego Aplicar, "
        .. "y reinicia REAPER.", T, 1) == 1 then
      reaper.ReaPack_BrowsePackages("js_ReaScriptAPI")
    end
    return
  end
  if M.mb("Nube Teclado necesita la extensión gratis js_ReaScriptAPI (una sola vez).\n\n"
      .. "¿La bajo ahora de GitHub (github.com/juliansader/ReaExtensions) a la carpeta UserPlugins de REAPER?",
      T, 4) ~= 6 then return end
  local ok, why = M.download_js()
  if ok then
    M.mb("Listo. Reinicia REAPER para que cargue la extensión y vuelve a prender Nube Teclado.", T, 0)
  else
    M.mb("No se pudo bajar: " .. why .. ".\n\nInstálala a mano: copia el archivo de github.com/juliansader/"
      .. "ReaExtensions en la carpeta UserPlugins de REAPER (Opciones > Mostrar carpeta de recursos) y reinicia.", T, 0)
  end
end

function M.start()
  if not reaper.JS_VKeys_GetState then M.get_js(); return false end
  if reaper.set_action_options then reaper.set_action_options(1 | 4) end  -- correrla otra vez la apaga; boton prendido
  M.restore_leftover()
  intercept(true)
  M.take(reaper.GetSelectedTrack(0, 0))
  if not M.track then tip("Nube Teclado: selecciona un track") else tip("Nube Teclado prendido") end
  return true
end

function M.stop()
  M.all_off()
  intercept(false)
  if M.track then M.release(M.track, M.saved) end
  M.track, M.saved = nil, nil
  save_ext(nil, nil)
  if reaper.set_action_options then reaper.set_action_options(8) end
  reaper.TrackCtl_SetToolTip("", 0, 0, true)
end

if NUBE_TECLADO_TEST then return M end  -- las pruebas cargan el modulo sin correrlo

if M.start() then
  local t_start = reaper.time_precise()
  local t_last = t_start
  local function loop()
    local now = reaper.time_precise()
    M.step(t_last, t_start)
    t_last = now
    reaper.defer(loop)
  end
  reaper.atexit(M.stop)
  loop()
end
