/**
 * @openterface/core - Shared types and utilities for Openterface Web.
 *
 * Provides shared interfaces for transport, device state, and WASM loading
 * used by both @openterface/usb and @openterface/webrtc packages.
 */

import type { InjectionKey, Ref } from 'vue'

/** Transport connection state */
export enum TransportState {
  Disconnected = 'disconnected',
  Connecting = 'connecting',
  Connected = 'connected',
  Error = 'error',
}

/** Device information exposed by a transport */
export interface TransportDeviceInfo {
  name: string
  firmwareVersion?: string
  targetConnected: boolean
  numLock: boolean
  capsLock: boolean
  scrollLock: boolean
}

/** HID transport interface used by control UI composables */
export interface HIDTransport {
  state: Ref<TransportState>
  deviceInfo: Ref<TransportDeviceInfo | null>
  isConnected: Ref<boolean>
  connect(): Promise<boolean>
  disconnect(): Promise<void>
  write(data: Uint8Array): Promise<void>
  queryDeviceInfo?(): Promise<void>
}

/** Vue injection key for the active HID transport */
export const HIDTransportKey: InjectionKey<HIDTransport> = Symbol('HIDTransport')

/** Load the Core WASM module (openterface.js) */
export async function loadWasm(): Promise<void> {
  if (typeof window === 'undefined') return
  if ((window as any)._wasmModule) return // already loaded

  // 加载 openterface.js 脚本
  await new Promise<void>((resolve, reject) => {
    const script = document.createElement('script')
    script.src = 'openterface.js'
    script.onload = () => resolve()
    script.onerror = () => reject(new Error('Failed to load openterface.js'))
    document.head.appendChild(script)
  })

  // 调用 createOpenterfaceModule() 初始化模块
  if (typeof (window as any).createOpenterfaceModule !== 'function') {
    throw new Error('createOpenterfaceModule is not defined after loading openterface.js')
  }

  try {
    const module = await (window as any).createOpenterfaceModule({
      locateFile: (path: string) => {
        if (path.endsWith('.wasm')) return 'openterface.wasm'
        return path
      }
    })

    // 设置全局引用
    ;(window as any)._wasmModule = module
    console.log('[Core] WASM module loaded successfully')
  } catch (err) {
    console.error('[Core] Failed to initialize WASM module:', err)
    throw new Error(`Core WASM initialization failed: ${err}`)
  }
}

/** HID command helpers (injected by transport implementations) */
export interface HidCommands {
  sendMouseAbsolute(button: number, x: number, y: number, wheel: number): void
}

export const HidCommandsKey: InjectionKey<HidCommands> = Symbol('HidCommands')

/** HID command builders — transport-agnostic composable */
export { useHidCommands } from './useHidCommands'

/** Paste text composable — transport-agnostic */
export { usePasteText } from './usePasteText'

/** Viewer keyboard composable — transport-agnostic */
export { useViewerKeyboard } from './useViewerKeyboard'
