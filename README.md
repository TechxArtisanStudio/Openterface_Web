# Openterface Web

Web-based USB HID client for Openterface devices. Connect and control target devices directly from your browser via Web Serial API.

## Architecture

```
Openterface_Web (this repo)                    Openterface_WebUI (submodule)
├── packages/                                  ├── packages/
│   ├── core/                    @openterface/core  │   ├── control-ui/      @openterface/control-ui
│   │   HID protocol, WASM,      ─────────────► │   ├── webrtc-core/     @openterface/webrtc-core
│   │   keyboard mapping          (npm dep)     │   └── webrtc/          @openterface/webrtc
│   └── usb/                     @openterface/usb
│       Web Serial HID app
└── submodules/
    └── Openterface_WebUI/  ← git submodule (shared UI + WebRTC client)
```

### Packages

| Package | Description |
|---------|-------------|
| `@openterface/core` | HID protocol (CH9329), WASM keymod, keyboard/mouse composables, serial frame builder |
| `@openterface/usb` | USB WebHID app — uses `@openterface/core` for protocol and `@openterface/control-ui` for UI |

### Shared Packages (from WebUI submodule)

| Package | Description |
|---------|-------------|
| `@openterface/control-ui` | Reusable Vue UI components: Layout, VideoStream, TopBar, BottomBar, StatusBar, etc. |
| `@openterface/webrtc-core` | WebRTC transport with CH9329→JSON frame translation |
| `@openterface/webrtc` | WebRTC client app (consumed by Openterface_Android) |

## Development

### Prerequisites

- Node.js 18+
- npm

### Setup

```bash
git clone https://github.com/TechxArtisanStudio/Openterface_Web.git
cd Openterface_Web
git submodule update --init --recursive
npm install
```

### USB App

```bash
npm run dev:usb          # Dev server (port 5173)
npm run build:usb        # Production build → dist/
npm run preview:usb      # Preview production build
```

### WASM Build

`packages/core/wasm/` is built from the `Openterface_Core` submodule with
Emscripten. Use emsdk **3.1.64** as CI does; `wasm-build/build.sh` refuses
older toolchains (the 3.1.6 package in Ubuntu 24.04 emits a module that fails
at runtime with `stringToNewUTF8 is not defined`).

```bash
npm run build:wasm       # requires emsdk 3.1.64 on PATH (or EMCC=<path-to-emcc>)
```

See [docs/testing-notes.md](docs/testing-notes.md) for multi-OS lab notes
(multi-boot switching, browser quirks, Windows automation).

### Preview on a test machine

`packages/core/wasm/` and `packages/usb/dist/` are git-ignored build outputs.
They are not refreshed when sources change, so on a machine whose checkout is
updated by copying files (for example a lab host reached over SSH), rebuild
before serving or the browser will keep running the previous bundle:

```bash
npm run build:wasm                  # only when packages/core/wasm/ is empty or stale (emsdk 3.1.64, as in CI)
bash scripts/preview-usb.sh --build # npm run build:usb, then serve on 0.0.0.0:4173
```

`scripts/preview-usb.sh` binds to all interfaces (`HOST=127.0.0.1` to keep it
local) and passes `--strictPort`, so a stale server already holding port 4173
fails loudly instead of silently moving to 4174.

Web Serial, WebHID and camera access require a secure context:
`http://localhost:4173` works, while a plain-HTTP LAN address such as
`http://192.168.1.65:4173` does not and the app falls back to its
"Limited Support" view (see [docs/browser-policies](docs/browser-policies/README.md)
for browser policies that pre-grant device access).

### Browser Policies

Web Serial, WebHID and camera access can be pre-granted to the dev/preview
origins with a managed browser policy, which avoids native device choosers that
cannot be automated. Sample policies for Chromium/Chrome/Edge on Linux and Edge
on Windows, plus the install instructions and the reasoning behind each value,
are in [docs/browser-policies](docs/browser-policies/README.md).

### WebRTC App

```bash
npm run dev:webrtc          # Dev server (port 5173)
npm run build:webrtc:android # Production build → dist/webrtc-android/
npm run preview:webrtc       # Preview production build
```

### Type Check

```bash
npm run typecheck
```

## Build Output

| Package | Output |
|---------|--------|
| `@openterface/usb` | `packages/usb/dist/` |
| `@openterface/webrtc` | `submodules/Openterface_WebUI/packages/webrtc/dist/webrtc-android/` |

The WebRTC output is consumed by [Openterface_Android](https://github.com/TechxArtisanStudio/Openterface_Android) via its Gradle build process.

## WebRTC Signaling

The WebRTC client communicates with the Android NanoHTTPD server:

| Endpoint | Method | Purpose |
|----------|--------|---------|
| `/` | GET | Serve index.html |
| `/offer` | POST | Submit SDP offer |
| `/sdp` | GET | Poll for SDP answer |
| `/ice` | POST | Submit ICE candidates |

DataChannel messages (JSON):
- **Keyboard:** `{"type": "keyboard", "keysym": number, "down": boolean}`
- **Mouse:** `{"type": "mouse", "buttonMask": number, "x": number, "y": number, "pressed": boolean}`

## Related Projects

- [Openterface_WebUI](https://github.com/TechxArtisanStudio/Openterface_WebUI) — Shared UI components and WebRTC client
- [Openterface_Android](https://github.com/TechxArtisanStudio/Openterface_Android) — Android app with WebRTC server
- [Openterface_Core](https://github.com/TechxArtisanStudio/Openterface_Core) — C library for HID key encoding (compiled to WASM)

## License

MIT
