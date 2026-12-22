// list_event_taps.swift
// Version: v1.1 (2026-12-22)
//   v1.1: separate PID column, owner name from the process path when the
//         process is not an app, notes on what the columns can and cannot show.
//   v1.0 (2026-12-22): first version.
//
// Lists every macOS event tap (a hook that sees keyboard and mouse events
// before applications do), with the process that owns it and the latency
// macOS reports for it. Used to find a program that slows input down.
//
// Run in Terminal:
//   swift list_event_taps.swift
//
// Reading the output:
// - "Mode" is how the tap was registered: "modify" taps can change or drop
//   events and macOS waits for them; "listen" taps only observe.
// - Only event taps are listed. Programs that intercept input at the HID
//   device level instead (for example Karabiner-Elements, which seizes the
//   device and re-posts events through its own virtual device) can modify
//   input without a "modify" tap, and that work does not appear here.
// - "Mouse" and "Keys" show whether the tap asked for mouse-moved or
//   key/modifier events.
// - The latency figures come from CGGetEventTapList. In testing, "avg" and
//   "max" were always equal, so treat them as an indicator of how far behind
//   a tap is, not as a true average.

import AppKit
import CoreGraphics
import Darwin

func eventTapList() -> [CGEventTapInformation] {
    var count: UInt32 = 0
    guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return [] }
    var taps = [CGEventTapInformation](repeating: CGEventTapInformation(), count: Int(count))
    guard CGGetEventTapList(count, &taps, &count) == .success else { return [] }
    return Array(taps.prefix(Int(count)))
}

func processName(_ pid: pid_t) -> String {
    if pid == 0 { return "(all processes)" }
    if let name = NSRunningApplication(processIdentifier: pid)?.localizedName { return name }
    var buffer = [CChar](repeating: 0, count: 4096)
    if proc_pidpath(pid, &buffer, UInt32(buffer.count)) > 0 {
        let path = String(cString: buffer)
        return (path as NSString).lastPathComponent
    }
    return "(unknown)"
}

func listens(_ mask: CGEventMask, _ type: CGEventType) -> Bool {
    return mask & (CGEventMask(1) << CGEventMask(type.rawValue)) != 0
}

func col(_ text: String, _ width: Int) -> String {
    let cut = String(text.prefix(width))
    return cut.padding(toLength: width, withPad: " ", startingAt: 0)
}

let taps = eventTapList()
if taps.isEmpty {
    print("No event taps found, or the list could not be read.")
    exit(0)
}

print(col("Owner", 32) + col("PID", 8) + col("Mode", 8) + col("Enabled", 9) + col("Mouse", 7) + col("Keys", 6) + col("avg usec", 10) + "max usec")
for tap in taps.sorted(by: { $0.maxUsecLatency > $1.maxUsecLatency }) {
    let mode = tap.options == .listenOnly ? "listen" : "modify"
    let mouse = listens(tap.eventsOfInterest, .mouseMoved) ? "yes" : "-"
    let keys = (listens(tap.eventsOfInterest, .flagsChanged) || listens(tap.eventsOfInterest, .keyDown)) ? "yes" : "-"
    print(col(processName(tap.tappingProcess), 32) + col(String(tap.tappingProcess), 8) + col(mode, 8)
          + col(tap.enabled ? "yes" : "no", 9) + col(mouse, 7) + col(keys, 6)
          + col(String(format: "%.0f", tap.avgUsecLatency), 10)
          + String(format: "%.0f", tap.maxUsecLatency))
}
