# Drafts: public posts about the macOS Siri input lag

Document version: v1.2 (2026-12-22)

- v1.2: filled in the Feedback Assistant number FB26085264.
- v1.1: filled in the macOS version and Mac model.
- v1: first version.

Drafts for three public venues, so the problem can be found by others and so Apple sees more than one report. Background and full measurements: [macos_siri_input_lag.md](macos_siri_input_lag.md).

## Before posting

- The Feedback Assistant number (FB26085264), macOS version (26.7.3, 25G342) and Mac model (Mac13,2) are filled in.
- Post the Apple Developer Forums version first, then link to it from the other two.
- Leave terminal prompt lines out of any pasted output: they show the username and hostname.
- The links below point at the working branch `claude/clever-lamport-3pqx63` of the public fork. If that branch is merged into the fork's default branch or deleted, update the links (or use commit permalinks) so they keep working.

Links used in the drafts:

- Writeup: <https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/docs/macos_siri_input_lag.md>
- Script: <https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/scripts/macos/list_event_taps.swift>

## 1. Apple Developer Forums

Suggested tags: Siri, macOS.

**Title:** Siri event taps add seconds of input latency; pointer lags while a modifier key is held (FB26085264)

**Body:**

```markdown
Filed as FB26085264. Posting here so others who hit this can find it and file duplicates referencing that number.

**Symptom**
With Siri enabled, moving the pointer while holding a modifier key (Shift, Control, Option or Command) makes it slow down drastically and stop tracking. The lag continues for up to about 5 seconds after the key is released, as if mouse events were queued and draining. It affects the desktop and every app; I first noticed it in a remote desktop client.

**Cause**
Siri and SiriNCService each register an active (kCGEventTapOptionDefault) event tap for keyboard events, apparently for Siri's keyboard shortcut. The latency CGGetEventTapList reports for these taps grows from milliseconds to seconds and does not recover. Turning Siri off removes both taps and the lag stops immediately.

**Measurements** (CGGetEventTapList latency in microseconds)

| Siri state | Siri | SiriNCService |
| --- | --- | --- |
| On, long-running | 5,730,754 | 5,724,934 |
| Just re-enabled (lag already noticeable) | 17,484 | (no tap yet) |
| Just after `killall Siri SiriNCService` | 460,226 | (no tap yet) |
| About 17 s later | 1,053,638 | 961,156 |
| Off | (no tap) | (no tap) |

Every other event tap on the system reported 0. Ruled out: Karabiner-Elements (no lag even while it captured and modified all input), mouse polling rate, and the remote desktop software.

**Things that don't help**
- Siri's keyboard shortcut has no Off option. Choosing "Customize..." and entering nothing displays "Customize..." but silently reverts to the previous shortcut.
- Restarting Siri: the latency builds up again within seconds.

**Workaround**
Turn Siri off in System Settings > Apple Intelligence & Siri.

**Reproduce / check your own Mac**
This small Swift script lists every event tap with its owner and reported latency: https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/scripts/macos/list_event_taps.swift. Run `swift list_event_taps.swift` after holding a modifier and moving the mouse for a few seconds. Full writeup: https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/docs/macos_siri_input_lag.md.

Environment: macOS 26.7.3 (25G342), Mac Studio 2022 (Mac13,2, M1 Ultra), USB mouse at 1000 Hz.
```

## 2. Moonlight wiki, Troubleshooting page

For the Moonlight wiki ([moonlight-stream/moonlight-docs](https://github.com/moonlight-stream/moonlight-docs), page `wiki/Troubleshooting.md`). It follows the page's existing style and would fit after "Missing mouse cursor". The wiki's contact page asks people not to open issues on that repository, so check whether it accepts pull requests; otherwise ask on Moonlight's Discord how to add it.

```markdown
### Mouse lags on macOS while holding a modifier key
* If the mouse slows down or stops tracking while you hold Shift, Control, Option or Command, and keeps lagging for a few seconds after you let go, the cause is usually Siri on the Mac client, not Moonlight. Siri's keyboard monitoring can fall seconds behind and delay all mouse input on the Mac, including the input Moonlight sends to the host.
* Check: move the mouse quickly while holding Shift on the Mac desktop with no stream running. If it lags there too, the problem is on the Mac.
* Fix: turn Siri off in System Settings > Apple Intelligence & Siri. Siri's keyboard shortcut cannot be turned off on its own.
* Reported to Apple as FB26085264. Details and a script to check for slow input hooks: https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/docs/macos_siri_input_lag.md
```

## 3. Apple Support Community

For [discussions.apple.com](https://discussions.apple.com), in the community for your macOS version. Written for everyday Mac users.

**Title:** Mouse lags or slows down while holding Shift, Command, Option or Control: Siri is the cause

**Body:**

```text
If your mouse pointer slows down or stops following your hand while you hold Shift, Command, Option or Control, and stays laggy for a few seconds after you let go, check whether Siri is turned on.

On my Mac Studio (macOS 26.7.3), Siri's background processes watch the keyboard for Siri's shortcut. Over time they fall seconds behind, and macOS holds back mouse movement while it waits for them. Turning Siri off fixed it immediately; turning it back on brought the lag back within seconds.

How to fix it:
1. Open System Settings > Apple Intelligence & Siri.
2. Turn Siri off.

Things that did not help:
- Changing Siri's keyboard shortcut. There is no option to turn the shortcut off, and leaving it set to "Customize..." with nothing entered silently goes back to the old shortcut.
- Restarting Siri. The lag came back within seconds.

I've reported this to Apple (FB26085264). If you have the same problem, please send feedback too (Feedback Assistant, or apple.com/feedback), since Apple gives more weight to issues many people report.

Technical details and measurements, for anyone interested: https://github.com/shaunchokshi/Sunshine/blob/claude/clever-lamport-3pqx63/docs/macos_siri_input_lag.md
```
