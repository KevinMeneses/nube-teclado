import AppKit
let a = CommandLine.arguments; let pid = pid_t(a[1])!
guard NSWorkspace.shared.frontmostApplication?.processIdentifier == pid else { print("not frontmost"); exit(1) }
let p = CGPoint(x: Double(a[2])!, y: Double(a[3])!)
for t in [CGEventType.leftMouseDown, .leftMouseUp] { CGEvent(mouseEventSource: nil, mouseType: t, mouseCursorPosition: p, mouseButton: .left)!.post(tap: .cghidEventTap); usleep(80000) }
