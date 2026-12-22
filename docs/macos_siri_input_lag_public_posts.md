# Drafts: public posts about the macOS Siri input lag

Document version: v1.5 (2026-12-22)

- v1.5: all three posts are published; recorded their links.
- v1.4: replaced the Apple Support Community draft with r/MacOS (Apple Support Community closed permanently on 2026-11-20); recorded the Moonlight wiki pull request and its final text.
- v1.3: links now point at the fork's default branch (master).
- v1.2: filled in the Feedback Assistant number FB26085264.
- v1.1: filled in the macOS version and Mac model.
- v1: first version.

Posts for three public venues, all published on 2026-12-22, so the problem can be found by others and so Apple sees more than one report. Background and full measurements: [macos_siri_input_lag.md](macos_siri_input_lag.md).

## Where each one stands

| Venue | Status |
| --- | --- |
| Apple Developer Forums | Posted: [thread 866353](https://developer.apple.com/forums/thread/866353) |
| Moonlight wiki | Submitted as [moonlight-stream/moonlight-docs#149](https://github.com/moonlight-stream/moonlight-docs/pull/149) on 2026-12-22 |
| r/MacOS | Posted: [r/MacOS thread](https://www.reddit.com/r/MacOS/comments/1yr2b8z/mouse_slows_down_or_lags_while_holding/) (replaces Apple Support Community, which closed permanently on 2026-11-20) |

## Notes used when posting

- The Feedback Assistant number (FB26085264), macOS version (26.7.3, 25G342) and Mac model (Mac13,2) are filled in.
- Post the Apple Developer Forums version first, then link to it from the r/MacOS post.
- Leave terminal prompt lines out of any pasted output: they show the username and hostname.
- The links below point at the fork's default branch (`master`), so they stay valid after the working branch is gone. If files are ever moved or renamed, use commit permalinks instead.

Links used in the drafts:

- Writeup: <https://github.com/shaunchokshi/Sunshine/blob/master/docs/macos_siri_input_lag.md>
- Script: <https://github.com/shaunchokshi/Sunshine/blob/master/scripts/macos/list_event_taps.swift>

## 1. Apple Developer Forums

Posted on 2026-12-22: <https://developer.apple.com/forums/thread/866353>. The text below is the draft it was posted from.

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
This small Swift script lists every event tap with its owner and reported latency: https://github.com/shaunchokshi/Sunshine/blob/master/scripts/macos/list_event_taps.swift. Run `swift list_event_taps.swift` after holding a modifier and moving the mouse for a few seconds. Full writeup: https://github.com/shaunchokshi/Sunshine/blob/master/docs/macos_siri_input_lag.md.

Environment: macOS 26.7.3 (25G342), Mac Studio 2022 (Mac13,2, M1 Ultra), USB mouse at 1000 Hz.
```

## 2. Moonlight wiki, Troubleshooting page

Submitted as [moonlight-stream/moonlight-docs#149](https://github.com/moonlight-stream/moonlight-docs/pull/149) on 2026-12-22, from branch `claude/clever-lamport-3pqx63` of the fork `shaunchokshi/moonlight-docs`. The repository accepts pull requests, and merges to its `master` publish the wiki automatically.

Final text as submitted, added to `wiki/Troubleshooting.md` after "Missing mouse cursor", plus a matching link in the page's list of issues:

```markdown
### Mouse lags on macOS while holding a modifier key
* If the mouse slows down or stops tracking while you hold Shift, Control, Option or Command on a Mac client, and keeps lagging for a few seconds after you let go, a likely cause is Siri on the Mac, not Moonlight.
    * Siri watches the keyboard for its keyboard shortcut. On some Macs this falls seconds behind, and macOS holds back all mouse input while it waits, including the input Moonlight sends to the host.
* To check: with no stream running, hold Shift and move the mouse quickly on the Mac desktop. If it lags there too, the problem is on the Mac.
* To fix: turn Siri off in System Settings > Apple Intelligence & Siri. Siri's keyboard shortcut cannot be turned off on its own.
* This has been reported to Apple as FB26085264. Details, measurements and a script that lists slow input hooks on a Mac: [macOS mouse lag caused by Siri](https://github.com/shaunchokshi/Sunshine/blob/master/docs/macos_siri_input_lag.md)
```

## 3. r/MacOS

Posted on 2026-12-22: <https://www.reddit.com/r/MacOS/comments/1yr2b8z/mouse_slows_down_or_lags_while_holding/>. The text below is the draft it was posted from.

Apple Support Community (discussions.apple.com) closed permanently on 2026-11-20, so this draft is for [r/MacOS](https://www.reddit.com/r/MacOS/) instead. Reddit uses markdown, so it can be pasted as-is. If the subreddit requires a flair, pick whichever fits bugs or discussion.

**Title:** Mouse slows down or lags while holding Shift/Cmd/Option/Ctrl? On my Mac it was Siri (macOS 26.7.3, FB26085264)

**Body:**

```markdown
If your pointer slows down or stops tracking while you hold a modifier key (Shift, Command, Option or Control), and stays laggy for a few seconds after you let go, check whether Siri is on.

**What I found**

Siri and SiriNCService each install a keyboard "event tap" (a hook macOS waits on before delivering input), apparently to watch for Siri's keyboard shortcut. Their reported latency grows from milliseconds to *seconds* and never recovers, and while a modifier is held, mouse movement queues up behind them.

| Siri state | Siri tap latency | SiriNCService tap latency |
| --- | --- | --- |
| On for a while | 5.73 s | 5.72 s |
| Just turned back on | 17 ms (already noticeable) | n/a |
| Seconds after restarting Siri | 0.46 s, then 1.05 s | 0.96 s |
| Off | no tap | no tap |

**Fix:** System Settings > Apple Intelligence & Siri > turn Siri off. The lag disappeared immediately, both on the desktop and in a remote desktop app (Moonlight) where I first noticed it.

**What didn't help**
- Changing Siri's keyboard shortcut. There's no Off option, and leaving it on "Customize..." with nothing entered silently reverts to the old shortcut.
- Restarting Siri (`killall Siri SiriNCService`). The lag came back within seconds.
- Ruled out: Karabiner-Elements, the mouse's polling rate, and the remote desktop software.

Mac Studio (M1 Ultra), macOS 26.7.3 (25G342).

**Reported to Apple as FB26085264.** If you're seeing this too, please file your own report in Feedback Assistant and mention FB26085264. Apple gives more weight to issues with multiple reports.

Full writeup and a small Swift script that lists every event tap on your Mac with its latency (handy for finding any app that slows input): https://github.com/shaunchokshi/Sunshine/blob/master/docs/macos_siri_input_lag.md
```
