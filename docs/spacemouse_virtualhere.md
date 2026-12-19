# SpaceMouse passthrough with VirtualHere

Document version: v1 (2026-12-19)

## Status

Working. Tested on 2026-12-19:

- 3Dconnexion's own test app on the Windows host responds to the SpaceMouse attached over VirtualHere.
- Autodesk Fusion on the Windows host works well with the SpaceMouse while being used through a Moonlight session.
- SolidWorks: not yet tested.

## Summary

Moonlight and Sunshine cannot pass a 3Dconnexion SpaceMouse through to the host. The working approach is to share the SpaceMouse as a USB device over the network with VirtualHere, separately from the Moonlight stream. The Windows host then sees a real SpaceMouse, and the normal 3Dconnexion driver (3DxWare 10) feeds it to Fusion and SolidWorks.

No changes to Moonlight or Sunshine are needed.

## Setup this applies to

| Role | Machine | Software |
| --- | --- | --- |
| Moonlight client, SpaceMouse plugged in here | macOS and Linux machines | Moonlight, VirtualHere USB Server |
| Sunshine host, CAD runs here | Windows 11 IoT Enterprise LTSC 2024 | Sunshine, VirtualHere USB Client, 3Dconnexion 3DxWare 10, Fusion, SolidWorks |

## How it works

```text
[SpaceMouse] --USB--> [Mac or Linux: VirtualHere server] --TCP 7575--> [Windows: VirtualHere client]
                                                                              |
                                                                              v
                                                         [3DxWare 10 driver] --> [Fusion / SolidWorks]

[Mac or Linux: Moonlight] <---------- video, audio, keyboard, mouse ----------> [Windows: Sunshine]
```

The two connections are independent. VirtualHere carries the SpaceMouse; Moonlight carries everything else.

## Why Moonlight and Sunshine cannot do this themselves

Findings from reading the code on 2026-12-19 (Sunshine fork at `30662b3`, `moonlight-common-c` at `ab8181c`, libvirtualhid at `2830a61`):

- **No protocol message for it.** The Moonlight input protocol (`moonlight-common-c`, `src/Input.h` and `src/Limelight.h`) only carries keyboard, mouse, scroll, touch, pen and game controller events (buttons, sticks, triggers, touchpad, motion, battery). There is no message for raw USB or HID data.
- **The client ignores the device.** Moonlight forwards only devices that SDL recognises as game controllers (`app/streaming/input/gamepad.cpp`), and sends them as Xbox- or PlayStation-style pads. A SpaceMouse is not recognised, and Fusion and SolidWorks would not treat a gamepad as a 3D mouse anyway.
- **The host cannot recreate it.** Sunshine creates virtual devices on Windows through LizardByte's libvirtualhid. Its public gamepad API only accepts normalised gamepad state, not raw HID reports.
- None of the Sunshine, moonlight-qt or awesome-sunshine repositories mention 3Dconnexion, SpaceMouse, spacenav or USB passthrough.

## Cost and licensing

- **VirtualHere server:** runs on the machine the USB device is plugged into (here, the Mac and the Linux machine). Licences are per server and tied to that server's hardware. Sharing a single USB device from a server is free; a licence (about $50 per server) is only needed to share more than one device at once from the same server. With one SpaceMouse per machine, no licence has been needed so far.
- **VirtualHere client:** free.
- **3DxWare 10:** free download from 3Dconnexion.
- A shared device can only be used by one client at a time.

## Setup

### 1. Prerequisites

- Use a wired SpaceMouse or a 3Dconnexion Universal Receiver. A SpaceMouse paired over Bluetooth cannot be shared; one paired to the USB receiver can.
- On the Windows host, allow inbound TCP 7575 through the firewall.

### 2. Windows host: install 3DxWare 10

1. Download 3DxWare 10 for Windows from 3Dconnexion's driver page (version 10.9.14 at the time of writing). Use 3Dconnexion's own site rather than download mirrors.
2. Close Fusion and SolidWorks, then run the installer. It runs fine from inside a Moonlight session and does not need the Microsoft Store. Restart if asked.
3. SolidWorks only: if the SpaceMouse does nothing, enable the 3Dconnexion add-in under **Tools > Add-ins**.

### 3. Mac or Linux: run the VirtualHere server

Download the server from virtualhere.com ("USB Server" software).

Free the device locally first, so the server can take it:

- macOS: quit 3Dconnexion's helper app (3DconnexionHelper) or disable it at login. Then install and start the VirtualHere USB Server app and grant the permission it asks for.
- Linux: stop `spacenavd` if it is installed, then start the server binary for your CPU in the background:

```bash
sudo systemctl stop spacenavd
```

```bash
chmod +x ./vhusbdx86_64
```

```bash
sudo ./vhusbdx86_64 -b
```

### 4. Windows host: attach the SpaceMouse with the VirtualHere client

1. Run `vhui64.exe` from the "USB Client" download.
2. The server normally appears on its own. If not, right-click **USB Hubs**, choose **Specify Hubs...**, and add `<server-ip>:7575`.
3. Expand the hub, right-click the 3Dconnexion device and choose **Use this device**.
4. Check that 3Dconnexion's app names the model and that its test responds on all six axes and the buttons.

### 5. Optional: attach automatically

- Right-click **USB Hubs** and choose **Install Client as a Service**, so the client runs without its window open.
- Right-click the device and choose **Auto-Use Device**, so it reattaches whenever the server is reachable.

## Day-to-day use

- Only one machine can hold the SpaceMouse at a time. To use it locally again, release it in the Windows client (or stop the server), then restart the local 3Dconnexion helper or `spacenavd`.
- To switch between the Mac and the Linux machine, release the device from one server and attach it from the other.
- Do not update SpaceMouse firmware while it is attached over VirtualHere. A network drop during an update could leave the device unusable. Update it on a machine where it is plugged in directly.

## Troubleshooting

| Symptom | Likely cause and fix |
| --- | --- |
| Server not listed in the Windows client | Firewall blocking TCP 7575, or discovery not crossing subnets. Add the server manually with **Specify Hubs...** |
| Device listed but cannot be used | A local program still holds it. Quit 3DconnexionHelper (macOS) or stop `spacenavd` (Linux). |
| Server asks for a licence | More than one device is being shared from that server. Share only the SpaceMouse, or buy a licence for that server. |
| Works in the 3Dconnexion test but not in SolidWorks | Enable the 3Dconnexion add-in under **Tools > Add-ins**. |
| Movement laggy or juddery | Check network load and Wi-Fi quality between the client machine and the host. If it stays poor, see the native option below. |

## Possible future work: native support in Moonlight and Sunshine

Not needed while VirtualHere works, but recorded in case latency or convenience becomes a problem. Both projects are GPLv3, so a native solution could be upstreamed.

Outline:

1. **moonlight-qt (macOS and Linux):** read the SpaceMouse as a raw HID device. Send a new "device arrived" message with its vendor ID, product ID and HID report descriptor, followed by its raw input reports.
2. **moonlight-common-c:** add the new message types to the protocol.
3. **Sunshine (Windows):** create a matching virtual HID device and replay the reports, so 3DxWare sees a real SpaceMouse.

Options for the Windows virtual device:

- **libvirtualhid (already used by Sunshine).** The LB-SAL-licensed broker and driver appear to already accept a "generic gamepad" with a caller-supplied HID descriptor, vendor ID and product ID (`broker_request_validation.hpp`; `libvirtualhid_umdf.cpp`, lines 565 to 581). The missing piece is a "submit raw report" call in the MIT-licensed part of the library, so no LB-SAL code would need changing. Driver-backed devices on Windows need a LizardByte licence (about $50) for the host. Caveats: this is from reading code, not testing; LizardByte could tighten validation in a later release; and LB-SAL limits use to personal, non-commercial purposes unless the purchased licence says otherwise.
- **Our own driver.** Microsoft's `vhidmini2` UMDF sample (MIT) or HIDMaestro (MIT) are possible starting points. No licence fee, but the driver must be signed: Microsoft attestation signing needs an EV code-signing certificate; test-signing mode is fine for one machine but not for distribution.

First step if this is ever pursued: on the Windows host, create a virtual device with a real SpaceMouse's descriptor, vendor ID and product ID, and confirm that 3DxWare accepts it, before writing any client code.

## References

- VirtualHere purchase and licensing: <https://www.virtualhere.com/purchase>
- VirtualHere USB Server for Windows licence: <https://virtualhere.com/node/1030>
- 3Dconnexion drivers (3DxWare 10): <https://3dconnexion.com/at/drivers/>
- libvirtualhid: <https://github.com/LizardByte/libvirtualhid>
- libvirtualhid Windows driver docs: <https://docs.lizardbyte.dev/projects/libvirtualhid/latest/md_docs_2windows-driver.html>
