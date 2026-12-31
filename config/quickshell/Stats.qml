pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
  id: stats
  property int subscribers: 0
  property var snapshot: ({ rows: [] })
  Process {
    id: stream
    command: [Quickshell.env("HOME") + "/.local/bin/system-info"]
    running: stats.subscribers > 0
    stdout: SplitParser {
      onRead: data => {
        try { stats.snapshot = JSON.parse(data) }
        catch (error) { console.warn("Invalid system info", error) }
      }
    }
  }
}
