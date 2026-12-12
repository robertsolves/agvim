// AgVim.app inside agvim Finder.app: posts AgVim's notifications (lib/attention), so
// they show AgVim's icon and name, where osascript's would show Script Editor's.
//   AgVim.app/Contents/MacOS/agvim-notify <title> <message>
// NSUserNotification, as UNUserNotificationCenter refuses an app signed for this Mac
// alone without asking. Clicking one opens this app, which brings AgVim to the front.
import Foundation

let args = CommandLine.arguments

if args.count >= 3 {
  let note = NSUserNotification()
  note.title = args[1]
  note.informativeText = args[2]
  NSUserNotificationCenter.default.deliver(note)
  // Delivery happens on another connection: give it a moment before exiting.
  RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
  exit(0)
}

let front = Process()
front.executableURL = URL(fileURLWithPath: "/bin/zsh")
front.arguments = ["-c", "\"$HOME/.local/bin/agvim\" _projects front >/dev/null 2>&1"]
try? front.run()
front.waitUntilExit()
