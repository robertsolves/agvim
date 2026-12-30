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
  final class DeliverDelegate: NSObject, NSUserNotificationCenterDelegate {
    var delivered = false
    func userNotificationCenter(_ center: NSUserNotificationCenter, didDeliver notification: NSUserNotification) {
      delivered = true
      CFRunLoopStop(CFRunLoopGetMain())
    }
  }
  let center = NSUserNotificationCenter.default
  let delegate = DeliverDelegate()
  center.delegate = delegate
  let note = NSUserNotification()
  note.title = args[1]
  note.informativeText = args[2]
  if args.count >= 5 && !args[3].isEmpty && !args[4].isEmpty {
    let ident = "\(args[3]):\(args[4])"
    note.userInfo = ["session": args[3], "window": args[4]]
    note.identifier = ident
    // Remove any stale delivered banner with the same id so macOS shows a new banner.
    for old in center.deliveredNotifications where old.identifier == ident {
      center.removeDeliveredNotification(old)
    }
  }
  center.deliver(note)
  let deadline = Date(timeIntervalSinceNow: 1.0)
  while !delegate.delivered && Date() < deadline {
    RunLoop.main.run(mode: .default, before: deadline)
  }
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
    if (try? proc.run()) != nil {
      DispatchQueue.global().async {
        let timer = DispatchSource.makeTimerSource(queue: .global())
        timer.schedule(deadline: .now() + 5.0)
        timer.setEventHandler {
          if proc.isRunning { proc.terminate() }
        }
        timer.resume()
        proc.waitUntilExit()
        timer.cancel()
        DispatchQueue.main.async {
          NSApp.terminate(nil)
        }
      }
    } else {
      NSApp.terminate(nil)
    }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    if let note = notification.userInfo?[NSApplication.launchUserNotificationUserInfoKey] as? NSUserNotification {
      openTarget(from: note)
      return
    }
    // Give didActivate a brief window if macOS delivers the click via delegate instead.
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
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
