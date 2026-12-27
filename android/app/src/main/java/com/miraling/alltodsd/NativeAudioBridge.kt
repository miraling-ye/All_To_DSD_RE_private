package com.miraling.alltodsd

/**
 * JNI bridge to liballtodsd_native.so:
 * - ARM64 native hardware-FMA realtime All-To-DSD DSP engine
 * - Direct Linux usbdevfs Isochronous UAC2 Native DSD / DoP USB DAC output driver
 */
object NativeAudioBridge {
    init {
        System.loadLibrary("alltodsd_native")
    }

    external fun nativeProbeUsbDac(rawDescriptors: ByteArray): String

    external fun nativeStartRealtime(
        usbFd: Int,
        rawDescriptors: ByteArray,
        inRate: Int,
        channels: Int,
        dsdMult: Int,
        jm21Mode: Int,
        useJm21: Boolean,
        wireFmt: Int // 0 = Native DSD_U32_BE, 1 = Native DSD_U32_LE, 2 = DoP v1.1
    ): String

    external fun nativeFeedPcmFloat(pcm: FloatArray, frames: Int): Int

    external fun nativeGetStats(): String

    external fun nativeStopRealtime()
}
