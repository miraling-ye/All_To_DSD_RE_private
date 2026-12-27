package com.miraling.alltodsd

import java.io.BufferedOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder

/**
 * Standard Sony DSF writer (4096-byte per-channel interleaved blocks).
 * Uses buffered streaming I/O for speed and matches src/dsf.cpp header layout exactly
 * (bits_per_sample = 1).
 */
class DsfWriter(
    private val file: File,
    private val channels: Int,
    private val dsdRate: Int
) {
    private val out = BufferedOutputStream(FileOutputStream(file), 65536)
    private var dataBytes: Long = 0L

    init {
        // Reserve 28 (DSD) + 52 (fmt) + 12 (data) = 92 bytes header
        out.write(ByteArray(92))
    }

    fun writeBlock(block4096: ByteArray) {
        out.write(block4096, 0, 4096)
        dataBytes += 4096L
    }

    fun finish(sampleCountPerChannel: Long) {
        out.flush()
        out.close()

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
        hdr.putInt(when (channels) {
            1 -> 1; 2 -> 2; 3 -> 3; 4 -> 4; 5 -> 5; 6 -> 6; else -> 7
        })
        hdr.putInt(channels)
        hdr.putInt(dsdRate)
        hdr.putInt(1) // matches src/dsf.cpp: bits per sample = 1
        hdr.putLong(sampleCountPerChannel)
        hdr.putInt(4096) // block size per channel
        hdr.putInt(0)    // reserved

        // data chunk header (12 bytes)
        hdr.put("data".toByteArray(Charsets.US_ASCII))
        hdr.putLong(dataChunkSize)

        RandomAccessFile(file, "rw").use { raf ->
            raf.seek(0L)
            raf.write(hdr.array())
        }
    }

    fun closeQuietly() {
        try { out.close() } catch (_: Exception) {}
    }
}
