# Testing and lab notes

Notes collected while testing the USB app on Linux and Windows machines, some
of them multi-boot. They cover environment pitfalls that look like application
bugs but are not.

## WASM build

- CI builds `packages/core/wasm/` with **emsdk 3.1.64**
  (`.github/workflows/deploy.yml`).
- `wasm-build/build.sh` requires Emscripten **>= 3.1.64** and exits with an
  error on older compilers. The `emscripten` package in Ubuntu 24.04 is 3.1.6:
  it rejects `EXPORT_KEEPALIVE` (< 3.1.27) and, even when that flag is omitted,
  produces a module that throws
  `ReferenceError: stringToNewUTF8 is not defined` at instantiation.
- Install the pinned toolchain before `npm run build:wasm`:

  ```bash
  git clone https://github.com/emscripten-core/emsdk.git
  cd emsdk
  ./emsdk install 3.1.64 && ./emsdk activate 3.1.64
  source ./emsdk_env.sh
  ```

- `packages/core/wasm/` is git-ignored. If `npm run build:wasm` is skipped, a
  checkout updated by copying files keeps serving the previous WASM binaries.

## Serial (CH340 / CH9329)

- The Gen1 serial bridge (`1a86:7523`) runs at **9600 baud**, matching
  `GENERATIONS.GEN1.baudrate`. `packages/usb` derives its legacy `USB.*`
  baudrate aliases from `GENERATIONS` so they cannot drift.
- With `SerialAllowAllPortsForUrls` on Linux, `navigator.serial.getPorts()`
  returns every serial port (`ttyS0`–`ttyS31`, 33 entries). The app selects the
  CH340 by USB vendor/product ID rather than taking `ports[0]`.
- `SerialAllowUsbDevicesForUrls` alone does not expose the CH340; see
  [browser-policies](browser-policies/README.md).

## WebHID (MS2109 / MS2130S)

- `WebUsbAllowDevicesForUrls` does not cover WebHID. Without
  `WebHidAllowAllDevicesForUrls` (or a prior "Grant HID Access" click), the
  native chooser cannot be confirmed through CDP, and cancelling it previously
  aborted the whole serial connection. The app now logs a hint and keeps the
  serial connection open with USB-mode status unavailable.
- On a machine with the HID policy applied, `navigator.hid.getDevices()`
  returns the MS2109 immediately and no chooser appears.

## Browsers on Linux test machines

- Chrome for Testing 131 stayed on `about:blank` with no rendered content on
  Linux Mint 21.3 (X11). The distribution Chromium (159 tested) renders and
  works with CDP (`--remote-debugging-port=9222`, `--password-store=basic`).
- Chrome for Testing reads managed policies from
  `/etc/opt/chrome_for_testing/policies/managed/`, not from Chromium's
  `/etc/chromium/policies/managed/`.
- On Arch Linux with KDE Plasma / Wayland, launch Chromium with
  `--ozone-platform=wayland` and the session's `XDG_RUNTIME_DIR` /
  `WAYLAND_DISPLAY` to get a working CDP target.

## Multi-boot test machines

- Firmware `BootOrder` may not point at the OS you want next, in which case
  `grub-reboot` from a Linux install is ignored because another loader runs
  first. On UEFI systems, schedule a one-shot boot from the running OS instead:

  ```bash
  efibootmgr                    # list BootXXXX entries
  sudo efibootmgr -n 0008       # boot entry 0008 once, then revert
  ```

  From Windows the equivalent is
  `bcdedit /set {fwbootmgr} bootsequence {GUID}` followed by a reboot.
- All operating systems on one machine share an IP address but present
  different SSH host keys. Throwaway automation should connect with
  `-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null` (or clean
  `known_hosts` between boots).

## Windows automation

- `schtasks /create ... /it` tasks may fail to run (`LastResult=1`) when the
  only session is the SSH logon session. Launch GUI tests from an interactive
  session and keep it alive while the browser runs.
- In `.cmd`/`.bat` scripts, prefix `npm`/`npx` with `call` (`call npm run ...`);
  without it the batch file stops after the first command.

## Secure context

Web Serial, WebHID and `getUserMedia` require a secure context. `localhost`
works; a plain-HTTP LAN origin does not and the app shows its "Limited
Support" view. Use an SSH tunnel/port-forward to reach the preview on
`http://localhost:4173`, and install the managed policies from
[browser-policies](browser-policies/README.md) for that origin.
