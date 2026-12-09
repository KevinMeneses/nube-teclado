import AppKit
// teclas de Mac: z=6 x=7 c=8 flecha der=124 ; Cmd+z
let pid = pid_t(CommandLine.arguments[1])!; let phase = CommandLine.arguments[2]
func front() -> Bool { NSWorkspace.shared.frontmostApplication?.processIdentifier == pid }
func tap(_ k: CGKeyCode, _ flags: CGEventFlags = []) { guard front() else { print("not front"); exit(1) }
  for d in [true, false] { let e = CGEvent(keyboardEventSource: nil, virtualKey: k, keyDown: d)!; e.flags = flags; e.post(tap: .cghidEventTap); usleep(150000) } }
func cmdz() { guard front() else { exit(1) }
  func ev(_ k: CGKeyCode, _ d: Bool, _ f: CGEventFlags) { let e = CGEvent(keyboardEventSource: nil, virtualKey: k, keyDown: d)!; e.flags = f; e.post(tap: .cghidEventTap); usleep(150000) }
  ev(55, true, .maskCommand); ev(6, true, .maskCommand); ev(6, false, .maskCommand); ev(55, false, []) }
if phase == "1" { tap(6); tap(7); tap(8); tap(124); tap(6); cmdz() }
else { tap(7) }   // en el track B: Re (base subida: 74)
print("ok \(phase)")
