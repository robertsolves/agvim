// AgVim.app inside agvim Finder.app: posts AgVim's notifications (lib/attention), so
// they show AgVim's icon and name, where osascript's would show Script Editor's.
//   AgVim.app/Contents/MacOS/agvim-notify <title> <message> [session] [window]
// NSUserNotification, as UNUserNotificationCenter refuses an app signed for this Mac
// alone without asking. Clicking one opens this app, which jumps to that project,
// worktree and tab and brings AgVim to the front.
import AppKit
import Foundation

let args = CommandLine.arguments

if args.count >= 3 && !args[1].hasPrefix("-") {
  let note = NSUserNotification()
  note.title = args[1]
  note.informativeText = args[2]
  if args.count >= 5 && !args[3].isEmpty && !args[4].isEmpty {
    note.userInfo = ["session": args[3], "window": args[4]]
    note.identifier = "\(args[3]):\(args[4])"
  }
  NSUserNotificationCenter.default.deliver(note)
  // Delivery happens on another connection: give it a moment before exiting.
  RunLoop.main.run(until: Date(timeIntervalSinceNow: 1))
  exit(0)
}

final class ClickHandler: NSObject, NSApplicationDelegate, NSUserNotificationCenterDelegate {
  private var handled = false

  private func openTarget(from note: NSUserNotification?) {
    guard !handled else { return }
    handled = true
    if let note = note {
      NSUserNotificationCenter.default.removeDeliveredNotification(note)
    }
    let session = note?.userInfo?["session"] as? String ?? ""
    let window = note?.userInfo?["window"] as? String ?? ""
    let proc = Process()
    proc.executableURL = URL(fileURLWithPath: "/bin/zsh")
    if !session.isEmpty && !window.isEmpty {
      proc.arguments = [
        "-c",
        "\"$HOME/.local/bin/agvim\" _attention jump \"$1\" \"$2\" >/dev/null 2>&1",
        "agvim",
        session,
        window,
      ]
    } else {
      proc.arguments = ["-c", "\"$HOME/.local/bin/agvim\" _projects front >/dev/null 2>&1"]
    }
    try? proc.run()
    proc.waitUntilExit()
    NSApp.terminate(nil)
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    if let note = notification.userInfo?[NSApplication.launchUserNotificationUserInfoKey] as? NSUserNotification {
      openTarget(from: note)
      return
    }
    // Give didActivate a brief window if macOS delivers the click via delegate instead.
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
      self?.openTarget(from: nil)
    }
  }

  func userNotificationCenter(_ center: NSUserNotificationCenter, didActivate notification: NSUserNotification) {
    openTarget(from: notification)
  }
}

let app = NSApplication.shared
let handler = ClickHandler()
NSUserNotificationCenter.default.delegate = handler
app.delegate = handler
app.run()
