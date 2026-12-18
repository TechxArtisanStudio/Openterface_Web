# Browser policies for Web Serial, WebHID and camera access

The USB app talks to the Openterface hardware through three browser APIs:

| API | Device | Purpose |
|---|---|---|
| Web Serial | CH340 `1a86:7523` | CH9329 serial bridge (keyboard / mouse / status) |
| WebHID | MS2109 `534d:2109` (plus CH9329 `1a86:e329`) | MS2109 USB mode / firmware queries |
| `getUserMedia` | MS2109 UVC `534d:2109` | HDMI capture |

Without a managed policy each API falls back to a native permission prompt or
device chooser. Those dialogs cannot be driven from DevTools/CDP, so on
unattended lab machines (and for automated tests) it is much easier to
pre-grant access to the dev/preview origins with the policy samples below.

## Why these specific policies

- **`SerialAllowAllPortsForUrls`** – `SerialAllowUsbDevicesForUrls` has no
  effect on the CH340 bridge: `navigator.serial.getPorts()` stays empty and the
  request prompt is shown again on every load. With `SerialAllowAllPortsForUrls`
  every serial port the system exposes is returned (on Linux `ttyS0`…`ttyS31`,
  33 ports), so the app must pick the CH340 by USB vendor/product ID
  (`0x1a86:0x7523`) instead of taking `ports[0]`.
- **`WebHidAllowAllDevicesForUrls`** – `WebUsbAllowDevicesForUrls` does **not**
  cover WebHID. Without the HID policy, "Grant HID Access" opens a native device
  chooser that cannot be confirmed via CDP. With it, `navigator.hid.getDevices()`
  returns the MS2109 and CH9329 devices immediately.
- **`WebHidAllowDevicesForUrls` / `WebUsbAllowDevicesForUrls`** – narrow
  allow-list entry for the MS2109 (`vendorId` 21325 = `0x534d`,
  `productId` 8457 = `0x2109`), kept as documentation of the device identity.
- **`VideoCaptureAllowedUrls`** – pre-grants camera access to the origin.

See [`chromium-managed-policy.json`](chromium-managed-policy.json) for the
complete policy object.

## Installing

### Linux (Chromium / Chrome / Edge)

Copy the JSON file into the browser's managed policy directory and restart the
browser:

```bash
sudo mkdir -p /etc/chromium/policies/managed
sudo cp docs/browser-policies/chromium-managed-policy.json /etc/chromium/policies/managed/openterface.json
```

Policy directories by browser:

| Browser | Directory |
|---|---|
| Chromium (Debian/Ubuntu/Mint/Arch) | `/etc/chromium/policies/managed/` |
| Google Chrome | `/etc/opt/chrome/policies/managed/` |
| Microsoft Edge | `/etc/opt/edge/policies/managed/` |

### Windows (Edge)

Run [`windows-edge-policy.ps1`](windows-edge-policy.ps1) in an elevated
PowerShell and restart Edge, then confirm the values under `edge://policy`.

## Adjusting origins

The samples allow `http://localhost:4173` (production preview via
`npm run preview:usb`) and `http://localhost:5173` (Vite dev server). To grant a
different origin, edit the URLs in both the JSON file and the PowerShell script.

## Secure context

Web Serial, WebHID and `getUserMedia` only work in a secure context.
`http://localhost:*` counts as secure; plain-HTTP LAN addresses such as
`http://192.168.1.65:4173` do not, and the app falls back to its
"Limited Support" view there.

## Verified on

- Linux Mint 21.3 (X11), Chromium 159.0.8154.58 — JSON policy in
  `/etc/chromium/policies/managed/`.
- Arch Linux (KDE Plasma / Wayland), Chromium 159.0.8154.112 — same JSON policy.
- Windows 11 23H2 (22631.6199), Edge 159.0.4402.55 — PowerShell script above.
