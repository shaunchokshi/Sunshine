# macOS client: mouse lag while holding a modifier key (Siri)

Document version: v1.5 (2026-12-22)

- v1.5: recorded the Apple Developer Forums and r/MacOS posts.
- v1.4: recorded the Moonlight wiki pull request; public drafts now target r/MacOS instead of the closed Apple Support Community.
- v1.3: recorded the Feedback Assistant number FB26085264.
- v1.2: filled in the macOS version and Mac model.
- v1.1: added notes on every process in the event tap list, confirmed script v1.1 works, linked the drafts for public posts.
- v1: first version.

## Status

Root cause found and worked around on 2026-12-22. Not a Moonlight or Sunshine problem. Reported to Apple through Feedback Assistant on 2026-12-22 as **FB26085264**. Public posts, all 2026-12-22:

- Apple Developer Forums: <https://developer.apple.com/forums/thread/866353>
- r/MacOS: <https://www.reddit.com/r/MacOS/comments/1yr2b8z/mouse_slows_down_or_lags_while_holding/>
- Moonlight wiki entry: submitted as [moonlight-stream/moonlight-docs#149](https://github.com/moonlight-stream/moonlight-docs/pull/149)

The text of each is in [macos_siri_input_lag_public_posts.md](macos_siri_input_lag_public_posts.md).

## Environment

- macOS 26.7.3 (build 25G342)
- Mac13,2 (Mac Studio 2022, M1 Ultra)
- Mouse: Razer Naga X (USB, `1532:0096`, 1000 Hz)

## Symptoms

- On the Mac Moonlight client, moving the mouse while holding a modifier key (Shift, Ctrl, Option or Cmd) made the cursor slow down drastically and stop tracking properly.
- The lag continued for up to about 5 seconds after releasing the modifier, as if mouse movement had been queued and was draining.
- It happened in both windowed and fullscreen Moonlight sessions.
- The Mac desktop itself also lagged when the mouse was moved very fast, with no stream running.

## Root cause

Siri on macOS installs two event taps (Siri and SiriNCService) that watch keyboard events, apparently for its keyboard shortcut. They are registered as "modify" taps, so macOS waits for them before passing input on. Their reported latency grew from milliseconds to seconds while Siri was enabled, and did not recover on its own. While a modifier was held, mouse movement queued behind those taps, which produced the lag and the slow drain after release.

## Fix and workarounds

- **Fix used:** turn Siri off in **System Settings > Apple Intelligence & Siri**. Both Siri taps disappear and the lag stops, in Moonlight and on the Mac desktop.
- **Siri's keyboard shortcut cannot be turned off on its own** in this macOS version. There is no Off option. Choosing **Customize...**, pressing nothing and clicking elsewhere makes the setting read just "Customize...", which looks like no shortcut, but it silently reverts to the previous shortcut.
- **Restarting Siri does not help.** After `killall Siri SiriNCService`, the taps come straight back and their latency builds up again within seconds.

## Ruled out

| Suspect | Test | Result |
| --- | --- | --- |
| Sunshine key repeat (Sunshine re-sends held keys about 25 times a second) | Key Repeat Delay set to 0, and Key Repeat Frequency set to 0 | Lag unchanged |
| Karabiner-Elements | Karabiner fully off; then Karabiner capturing all input in EventViewer and modifying events (mouse button 3 launching Calculator) | No lag in either case |
| Mouse polling rate (Razer Naga X, `1532:0096`, 1000 Hz) | Not changed; lag disappeared with Siri off at the same rate | Not the cause |
| Other event taps (NoMachine `nxnode.bin`, Notification Center, ViewBridgeAuxiliary, universalaccessd, Moonlight) | Listed with the script | All showed 0 latency, or were disabled |

## Measurements

Taken on the Mac with [`scripts/macos/list_event_taps.swift`](../scripts/macos/list_event_taps.swift) (v1.0 at the time; v1.1, which adds a PID column, was confirmed working at 14:31:08Z). Latency is in microseconds as reported by macOS. Times are UTC.

| Time (2026-12-22) | Siri state | Siri tap latency | SiriNCService tap latency | Observed |
| --- | --- | --- | --- | --- |
| 14:02:58Z | On (long-running) | 5,730,754 (about 5.7 s) | 5,724,934 (about 5.7 s) | Lag with modifier held, up to about 5 s after release |
| 14:09:40Z | Off | (no tap) | (no tap) | No lag |
| 14:11:53Z | Just turned back on | 17,484 (about 17 ms) | (no tap) | Lag already noticeable |
| 14:13:28Z | `killall Siri SiriNCService` | | | |
| 14:13:42Z | On, just restarted | 460,226 (about 0.46 s) | (no tap) | Lag back immediately |
| 14:13:59Z | On, after waiting | 1,053,638 (about 1.05 s) | 961,156 (about 0.96 s) | Lag building up, not decaying |
| 14:15:47Z, 14:15:58Z, 14:18:30Z | Off | (no tap) | (no tap) | No lag in Moonlight or on the Mac desktop, including while Karabiner captured and modified all input |

Notes on the figures:

- The "avg" and "max" latency were equal in every sample, so they look more like an indicator of how far behind a tap is than a true average.
- Karabiner's tap (Karabiner-Core-Service) always showed as "listen", even while Karabiner was modifying events. That is expected: the Mode column describes how a tap was registered, and Karabiner modifies input at the HID device level (seizing the device and re-posting through its own virtual device), not through a tap. The script cannot see HID-level interception.

## What each process in the event tap list is

Output of script v1.1 with Siri off (2026-12-22T14:31:08Z), with notes. "Enabled: no" means the tap is currently switched off and has no effect on input.

| Owner | Mode | Enabled | Mouse | Keys | What it is and why it appears |
| --- | --- | --- | --- | --- | --- |
| Siri, SiriNCService (only when Siri is on) | modify | yes | - | yes | Siri and a Siri helper service. They watch keyboard events, apparently to detect Siri's keyboard shortcut (such as pressing Command twice). Because they are "modify" taps, macOS waits for them before delivering input. These are the cause of the lag. |
| Karabiner-Core-Service | listen | yes | yes | - | Karabiner-Elements' background service. It only observes mouse events through this tap. Its actual remapping happens at the HID device level, so it shows as "listen" even while it is modifying input. Tested: no lag, even while capturing and modifying all input. |
| Moonlight | listen | no | - | - | A tap owned by the Moonlight client, most likely created by the SDL library Moonlight uses for input. It was switched off because no stream was running, and it does not watch mouse movement or keys. |
| nxnode.bin | modify | no | yes | yes | NoMachine (remote desktop) session process. It uses this tap to capture and inject keyboard and mouse input during a NoMachine session, and it is switched off when no session is active. |
| ViewBridgeAuxiliary (two processes) | listen | yes | - | yes | Apple system helper that draws parts of other apps' windows in a separate process (for example some system panels). It observes keyboard events. There appear to be separate instances for different sessions or host processes, hence two PIDs. |
| Notification Center | listen | yes | - | - | Apple's Notification Center. It observes other event types, not mouse movement or keys. |
| universalaccessd (three taps) | listen | two no, one yes | varies | varies | Apple's accessibility service, behind features such as Sticky Keys, Slow Keys, Mouse Keys and Zoom. Each feature has its own tap; the ones for features that are off are switched off. |

The descriptions of Apple's processes are based on their names and what the taps watch, not on Apple documentation.

## Diagnostic script

[`scripts/macos/list_event_taps.swift`](../scripts/macos/list_event_taps.swift) lists every event tap, its owner, whether it watches mouse movement or keys, and its reported latency. It needs the Xcode command line tools (macOS offers to install them the first time `swift` is run).

```bash
swift list_event_taps.swift
```

To catch a slow tap, reproduce the lag first (for example, hold a modifier and move the mouse fast), then run the script. Rows are sorted by latency, worst first. A "modify" tap with "yes" under Keys or Mouse and a latency in the thousands of microseconds or more is the likely culprit.

## Reporting to Apple

The right channel is **Feedback Assistant**, Apple's official bug reporting tool. It gives the report a tracking number (FB followed by digits) and attaches system diagnostics automatically.

1. Open the **Feedback Assistant** app on the Mac (it is built in; search for it in Spotlight), or go to <https://feedbackassistant.apple.com>, and sign in with an Apple Account.
2. Create a new report for **macOS**, and pick the Siri area if offered.
3. Paste the draft below, filling in the macOS version and Mac model. These commands print them:

```bash
sw_vers
```

```bash
sysctl -n hw.model
```

4. Let Feedback Assistant collect the system diagnostics it asks for. Ideally reproduce the lag (Siri on, hold a modifier, move the mouse) just before submitting, so the diagnostics cover it.
5. Attach the script and its output.
6. Record the FB number here once submitted. Done: **FB26085264** (2026-12-22).

Optional, for visibility: after filing, post a short summary with the FB number on the Apple Developer Forums.

### Draft report

```text
Title: Siri event taps block input for seconds, causing mouse lag while a modifier key is held

Summary:
With Siri enabled, the Siri and SiriNCService processes register active ("modify") Quartz event taps for keyboard events. Their latency, as reported by CGGetEventTapList, grows from milliseconds to several seconds and does not recover. While a modifier key (Shift, Control, Option or Command) is held, mouse movement is delayed behind these taps: the pointer slows drastically, stops tracking, and keeps lagging for up to about 5 seconds after the key is released. Turning Siri off removes both taps and the lag stops immediately.

Environment:
- macOS version: 26.7.3 (25G342)
- Mac model: Mac13,2 (Mac Studio 2022, M1 Ultra)
- Mouse: Razer Naga X (USB, 1000 Hz); also reproduced on the desktop with fast mouse movement
- Siri keyboard shortcut: default

Steps to reproduce:
1. Enable Siri in System Settings > Apple Intelligence & Siri.
2. Hold a modifier key (for example Shift) and move the mouse quickly for a few seconds.
3. Observe pointer lag that continues after releasing the key.
4. Read the event tap list with CGGetEventTapList (attached script list_event_taps.swift).

Expected: Holding a modifier key does not affect pointer movement, and Siri's event taps add negligible latency.
Actual: Siri's taps report latency of up to 5.7 seconds, and pointer movement is delayed accordingly.

Measurements (CGGetEventTapList latency, microseconds):
- Siri on, long-running: Siri 5,730,754; SiriNCService 5,724,934
- Siri just re-enabled: Siri 17,484 (lag already noticeable)
- After killall Siri SiriNCService: Siri 460,226, then about 17 seconds later Siri 1,053,638 and SiriNCService 961,156
- Siri off: no Siri taps, no lag

Additional notes:
- Siri's keyboard shortcut cannot be disabled on its own: there is no Off option. Selecting "Customize..." and entering nothing shows "Customize..." but silently reverts to the previous shortcut.
- Restarting Siri (killall Siri SiriNCService) does not help; the latency builds up again within seconds.
- No other event tap on the system showed measurable latency.
```
