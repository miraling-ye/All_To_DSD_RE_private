package com.miraling.alltodsd

/**
 * JNI bridge to liballtodsd_native.so:
 * - ARM64 native hardware-FMA realtime All-To-DSD DSP engine
 * - Direct Linux usbdevfs Isochronous UAC2 Native DSD / DoP USB DAC output driver
 * - Zero-SRC Bit-Perfect native FLAC/WAV direct USB DSD player (bypasses Android AudioFlinger & MediaCodec)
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
        wireFmt: Int
    ): String

    external fun nativeFeedPcmFloat(pcm: FloatArray, frames: Int): Int

    external fun nativeGetStats(): String

    external fun nativeStopRealtime()

    external fun nativeStartDirectPlay(
        fileFd: Int,
        usbFd: Int,
        rawDescriptors: ByteArray,
        dsdMult: Int,
        jm21Mode: Int,
        useJm21: Boolean,
        wireFmt: Int
    ): String

    external fun nativeToggleDirectPause(): Boolean

    external fun nativeIsDirectRunning(): Boolean

    external fun nativeGetDirectStats(): String

    // Returns [sampleRateHz, bitDepth] of active direct lossless stream
    external fun nativeGetDirectFormat(): IntArray

    external fun nativeStopDirectPlay()

    external fun nativeBenchmarkDsp(dsdMult: Int): String
}
