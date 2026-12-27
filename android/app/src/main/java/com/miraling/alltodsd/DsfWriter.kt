package com.miraling.alltodsd

import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Standard Sony DSF writer (4096-byte per-channel interleaved blocks).
 */
class DsfWriter(
    file: File,
    private val channels: Int,
    private val dsdRate: Int,
    private val bitOrderMsbFirst: Boolean
) {
    private val raf = RandomAccessFile(file, "rw")
    private var dataBytes: Long = 0L

    init {
        raf.setLength(0L)
        // Reserve 28 (DSD) + 52 (fmt) + 12 (data) = 92 bytes header
        raf.write(ByteArray(92))
    }

    fun writeBlock(block4096: ByteArray) {
        raf.write(block4096, 0, 4096)
        dataBytes += 4096L
    }

    fun finish(sampleCountPerChannel: Long) {
        val totalFileSize = 92L + dataBytes
        val dataChunkSize = 12L + dataBytes

        val hdr = ByteBuffer.allocate(92).order(ByteOrder.LITTLE_ENDIAN)
        // DSD chunk (28 bytes)
        hdr.put("DSD ".toByteArray(Charsets.US_ASCII))
        hdr.putLong(28L)
        hdr.putLong(totalFileSize)
        hdr.putLong(0L) // no ID3v2 pointer

        // fmt chunk (52 bytes)
        hdr.put("fmt ".toByteArray(Charsets.US_ASCII))
        hdr.putLong(52L)
        hdr.putInt(1) // format version
        hdr.putInt(0) // DSD raw
        hdr.putInt(if (channels == 1) 1 else 2) // channel type: 1=mono, 2=stereo
        hdr.putInt(channels)
        hdr.putInt(dsdRate)
        // Bit-per-sample field: 1 = LSB-first (FIR), 8 = MSB-first (JM21) or standard 1
        // Note: DSF spec uses 1 (LSB-first) and 8 (MSB-first); JM21 wire order matches bit-per-sample=1/8
        hdr.putInt(if (bitOrderMsbFirst) 8 else 1)
        hdr.putLong(sampleCountPerChannel)
        hdr.putInt(4096) // block size per channel
        hdr.putInt(0)    // reserved

        // data chunk header (12 bytes)
        hdr.put("data".toByteArray(Charsets.US_ASCII))
        hdr.putLong(dataChunkSize)

        raf.seek(0L)
        raf.write(hdr.array())
        raf.close()
    }

    fun closeQuietly() {
        try { raf.close() } catch (_: Exception) {}
    }
}
