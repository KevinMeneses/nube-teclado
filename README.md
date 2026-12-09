<!-- en -->
# Nube Teclado

A [REAPER](https://www.reaper.fm) action that turns your computer keyboard into an invisible MIDI keyboard for the
selected track, part of the [Nube plugins](https://github.com/KevinMeneses/nube-plugins). No Virtual MIDI Keyboard
window: press the shortcut, play, press it again.

- Plays the **selected track**: on start it sets its input to *Virtual MIDI keyboard*, arms it and turns monitoring
  on; if you select another track it follows and gives the previous one back; when you turn it off every track is as
  it was (if REAPER closes while it is on, the original state is saved in the project and given back the next time you turn it on there).
- Same layout as REAPER's Virtual MIDI Keyboard: `Z S X D C V G B H N J M , L . ; /` and one octave up
  `Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P [ = ]`. Arrows: left/right octave, up/down velocity.
- While it is on, those keys don't reach REAPER (no splitting items or moving the cursor). Everything else does: the
  shortcut to turn it off, space to play, Cmd+S. It only plays when REAPER is in front, and nothing plays while a
  modifier is held.
- Lights its toolbar button while it is on.

**Needs** the free [js_ReaScriptAPI](https://forum.cockos.com/showthread.php?t=212174) extension: REAPER's own "send
all keyboard input to VKB" only works with the VKB window open, and on macOS that window always floats on top. You don't have to get it first:
if it's missing, the first time you turn Nube Teclado on it opens ReaPack on js_ReaScriptAPI (one click), or without
ReaPack it offers to download it into `UserPlugins` (pinned v1.310 from the author's GitHub, size checked). Either way,
restart REAPER once. ReaPack itself can't install it along with this package: it has no dependencies, and shipping the
file here would clash with everyone who already has it.

**Install** — with [ReaPack](https://reapack.com): install **Nube Teclado** from `https://github.com/KevinMeneses/nube-plugins/raw/main/index.xml`. Or on macOS `./install.sh` (links the
script and downloads js_ReaScriptAPI if missing; restart REAPER), then load `Nube Teclado.lua` as a ReaScript. Give it
a shortcut (e.g. Ctrl+K) and, if you like, a toolbar button.

**How it was made** — designed and built with [Claude Code](https://claude.com/claude-code). `tests/run.sh` runs it in
a separate REAPER instance with its own configuration, types real keys and checks the notes that reach the track,
that the arrows don't move the cursor and that every track is restored.

**License** — GPL-3.0-or-later (see `LICENSE`).

---

## Español

Una acción de REAPER que convierte el teclado de la Mac en un teclado MIDI invisible para el track seleccionado. Sin
la ventana del Virtual MIDI Keyboard: aprietas el atajo, tocas, lo aprietas otra vez.

### Uso

1. Selecciona el track con el instrumento (Nube Synth, Nube Sampler o cualquiera).
2. Aprieta el atajo (p. ej. **Ctrl+K**) o el botón de la barra: se prende (el botón se ilumina).
3. Toca:
   - fila de abajo `Z S X D C V G B H N J M , L . ; /` = Do 4 a Mi 5 (como el Virtual MIDI Keyboard);
   - fila de arriba `Q 2 W 3 E R 5 T 6 Y 7 U I 9 O 0 P [ = ]` = una octava más arriba;
   - flechas **izquierda / derecha** = bajar / subir octava; **arriba / abajo** = más / menos fuerza (velocity).
     Un aviso junto al mouse dice dónde quedó.
4. Aprieta el atajo otra vez para apagarlo.

Qué hace con el track: al prender le pone entrada *Virtual MIDI keyboard* (todos los canales), lo arma y prende el
monitoreo. Si seleccionas otro track, se pasa a ese y devuelve el anterior. Al apagar todo vuelve a como estaba. Si
REAPER se cierra con el teclado prendido, lo de antes queda guardado en el proyecto y se devuelve la próxima vez que lo prendas ahí.

Mientras está prendido esas teclas (y las flechas) no le llegan a REAPER: no cortan items ni mueven el cursor. El
resto sí: el atajo para apagarlo, la barra espaciadora, Cmd+S. Solo suena con REAPER al frente, y con un modificador
apretado (Cmd, Option, Shift, Control) no suena. Como está armado, si grabas queda la toma MIDI en el track.

### Instalar

Necesita la extensión gratis **js_ReaScriptAPI**. Sin ella no se puede: el "Send all keyboard input to VKB" de
REAPER solo funciona con la ventana del teclado virtual abierta (cerrada o escondida en un docker no llega nada,
probado), y en Mac esa ventana siempre queda encima.

No hace falta conseguirla antes: si falta, la primera vez que prendes Nube Teclado abre ReaPack en js_ReaScriptAPI
(un clic: Instalar y Aplicar) o, sin ReaPack, pregunta si la baja de GitHub a `UserPlugins` (versión fija v1.310 del
repositorio de su autor; revisa el tamaño). En los dos casos hay que reiniciar REAPER una vez. ReaPack no la puede
instalar junto con este paquete: no maneja dependencias, y meter el archivo aquí chocaría con quien ya la tiene.

- Con ReaPack: instala **Nube Teclado** (repositorio Nube plugins). La acción queda registrada.
- En Mac sin ReaPack: `./install.sh` enlaza el script en `Scripts/Nube Teclado` y, si falta, baja js_ReaScriptAPI a
  `UserPlugins` (reinicia REAPER). Después: *Acciones > Mostrar lista > Nueva acción > Cargar ReaScript* y elige
  `Nube Teclado.lua`.

Atajo: en la lista de acciones, busca "Nube Teclado", *Agregar...* y aprieta Ctrl+K (o el que quieras).
Botón: clic derecho en una barra de herramientas > *Personalizar barra* > *Agregar* > "Nube Teclado"; se ilumina
mientras está prendido. REAPER no deja poner botones propios en el panel del track.

### Pruebas

`tests/run.sh` abre un REAPER aparte con su propia configuración (el tuyo no se toca), le manda teclas de verdad
(solo mientras está al frente: unos 20 s) y revisa las notas que llegan al track, que Cmd+Z no suene, que las flechas
no muevan el cursor, que siga al track nuevo y que todo vuelva a como estaba. Necesita que el proceso que la corre
tenga permiso de Accesibilidad (para mandar teclas).

`tests/run_js.sh bajar` y `tests/run_js.sh reapack` prueban la primera vez sin la extensión, en un REAPER aparte con
una configuración sin js_ReaScriptAPI: sin ReaPack la baja (y revisa el tamaño); con ReaPack abre su buscador.
