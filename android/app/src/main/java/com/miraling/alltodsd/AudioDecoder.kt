package com.miraling.alltodsd

import android.content.Context
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import android.os.Build
import java.io.BufferedInputStream
import java.io.File
import java.io.FileInputStream
import java.io.InputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.min
import kotlin.math.pow

data class AudioHeader(
    val sampleRate: Int,
    val channels: Int,
    val estimatedFrames: Long
)

/**
 * Low-memory streaming multi-format Android audio decoder:
 * 1. Streaming lossless WAV reader (8/16/24/32-bit PCM & 32/64-bit IEEE float)
 * 2. Streaming Android hardware MediaExtractor + MediaCodec decoder
 *    (FLAC, MP3, M4A/AAC, OGG, OPUS, ...) supporting 16/24/32-bit & float PCM output.
 *
 * Peak memory stays < 1 MB regardless of track duration (prevents OOM on DSD256/512).
 */
object AudioDecoder {

    private const val CHUNK_FRAMES = 4096

    suspend fun streamDecode(
        context: Context,
        uri: Uri,
        displayName: String,
        onHeader: suspend (AudioHeader) -> Unit,
        onChunk: suspend (DoubleArray, Int) -> Unit
    ) {
        val ext = displayName.substringAfterLast('.', "").lowercase()
        if (ext == "wav" || ext == "wave") {
            val handled = try {
                context.contentResolver.openInputStream(uri)?.use { raw ->
                    streamDecodeWav(BufferedInputStream(raw, 65536), onHeader, onChunk)
                } ?: false
            } catch (_: Exception) {
                false
            }
            if (handled) return
        }
        streamDecodeMediaCodec(context, uri, null, onHeader, onChunk)
    }

    suspend fun streamDecodeFile(
        file: File,
        onHeader: suspend (AudioHeader) -> Unit,
        onChunk: suspend (DoubleArray, Int) -> Unit
    ) {
        val ext = file.name.substringAfterLast('.', "").lowercase()
        if (ext == "wav" || ext == "wave") {
            val handled = try {
                FileInputStream(file).use { raw ->
                    streamDecodeWav(BufferedInputStream(raw, 65536), onHeader, onChunk)
                }
            } catch (_: Exception) {
                false
            }
            if (handled) return
        }
        streamDecodeMediaCodec(null, null, file.absolutePath, onHeader, onChunk)
    }

    private fun readFully(ins: InputStream, buf: ByteArray, off: Int, len: Int): Int {
        var total = 0
        while (total < len) {
            val r = ins.read(buf, off + total, len - total)
            if (r <= 0) break
            total += r
        }
        return total
    }

    private fun skipFully(ins: InputStream, bytes: Long) {
        var rem = bytes
        val scratch = ByteArray(4096)
        while (rem > 0) {
            val r = ins.read(scratch, 0, min(rem, scratch.size.toLong()).toInt())
            if (r <= 0) break
            rem -= r
        }
    }

    private suspend fun streamDecodeWav(
        ins: InputStream,
        onHeader: suspend (AudioHeader) -> Unit,
        onChunk: suspend (DoubleArray, Int) -> Unit
    ): Boolean {
        val riff = ByteArray(12)
        if (readFully(ins, riff, 0, 12) < 12) return false
        if (String(riff, 0, 4, Charsets.US_ASCII) != "RIFF" ||
            String(riff, 8, 4, Charsets.US_ASCII) != "WAVE") return false

        var fmt = 0
        var ch = 0
        var rate = 0
        var bits = 0
        var dataLen = -1L

        val hdr = ByteArray(8)
        while (readFully(ins, hdr, 0, 8) == 8) {
            val id = String(hdr, 0, 4, Charsets.US_ASCII)
            val sz = ByteBuffer.wrap(hdr, 4, 4).order(ByteOrder.LITTLE_ENDIAN).int.toLong() and 0xFFFFFFFFL
            if (id == "fmt ") {
                if (sz < 16 || sz > 65536) return false
                val body = ByteArray(sz.toInt())
                if (readFully(ins, body, 0, body.size) < body.size) return false
                val bb = ByteBuffer.wrap(body).order(ByteOrder.LITTLE_ENDIAN)
                fmt = bb.getShort(0).toInt() and 0xFFFF
                ch = bb.getShort(2).toInt() and 0xFFFF
                rate = bb.getInt(4)
                bits = bb.getShort(14).toInt() and 0xFFFF
                if (fmt == 0xFFFE && body.size >= 26) {
                    fmt = bb.getShort(24).toInt() and 0xFFFF
                }
                if ((sz and 1L) != 0L) skipFully(ins, 1)
            } else if (id == "data") {
                dataLen = sz
                break
            } else {
                skipFully(ins, sz + (sz and 1L))
            }
        }

        if (dataLen <= 0 || ch <= 0 || rate <= 0 || bits <= 0 || (bits and 7) != 0) return false
        val bps = bits / 8
        val frameBytes = bps * ch
        val totalFrames = dataLen / frameBytes
        onHeader(AudioHeader(rate, ch, totalFrames))

        val norm = if (fmt == 3) 1.0 else 2.0.pow(-(bits - 1))
        val rawBuf = ByteArray(CHUNK_FRAMES * frameBytes)
        val outBuf = DoubleArray(CHUNK_FRAMES * ch)
        var remainingBytes = dataLen

        while (remainingBytes >= frameBytes) {
            val want = min(rawBuf.size.toLong(), remainingBytes).toInt()
            val got = readFully(ins, rawBuf, 0, want)
            if (got < frameBytes) break
            val frames = got / frameBytes
            val bb = ByteBuffer.wrap(rawBuf, 0, frames * frameBytes).order(ByteOrder.LITTLE_ENDIAN)
            val nSamples = frames * ch
            for (i in 0 until nSamples) {
                val p = i * bps
                outBuf[i] = when {
                    fmt == 3 && bits == 32 -> bb.getFloat(p).toDouble()
                    fmt == 3 && bits == 64 -> bb.getDouble(p)
                    bits == 8 -> ((rawBuf[p].toInt() and 0xFF) - 128) * norm
                    bits == 16 -> bb.getShort(p).toInt() * norm
                    bits == 24 -> {
                        val b0 = rawBuf[p].toInt() and 0xFF
                        val b1 = rawBuf[p + 1].toInt() and 0xFF
                        val b2 = rawBuf[p + 2].toInt()
                        ((b2 shl 16) or (b1 shl 8) or b0) * norm
                    }
                    bits == 32 -> bb.getInt(p) * norm
                    else -> 0.0
                }
            }
            onChunk(outBuf, frames)
            remainingBytes -= (frames * frameBytes).toLong()
        }
        return true
    }

    private suspend fun streamDecodeMediaCodec(
        context: Context?,
        uri: Uri?,
        filePath: String?,
        onHeader: suspend (AudioHeader) -> Unit,
        onChunk: suspend (DoubleArray, Int) -> Unit
    ) {
        val extractor = MediaExtractor()
        if (filePath != null) {
            extractor.setDataSource(filePath)
        } else {
            extractor.setDataSource(context!!, uri!!, null)
        }

        var trackIndex = -1
        var format: MediaFormat? = null
        for (i in 0 until extractor.trackCount) {
            val f = extractor.getTrackFormat(i)
            val mime = f.getString(MediaFormat.KEY_MIME) ?: continue
            if (mime.startsWith("audio/")) {
                trackIndex = i
                format = f
                break
            }
        }
        if (trackIndex < 0 || format == null) {
            extractor.release()
            throw IllegalArgumentException("未在文件中找到音频轨道")
        }

        extractor.selectTrack(trackIndex)
        val mime = format.getString(MediaFormat.KEY_MIME)!!
        var sampleRate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        var channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val durationUs = if (format.containsKey(MediaFormat.KEY_DURATION)) {
            format.getLong(MediaFormat.KEY_DURATION)
        } else 0L
        var pcmEncoding = AudioFormat.ENCODING_PCM_16BIT
        if (format.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
            pcmEncoding = format.getInteger(MediaFormat.KEY_PCM_ENCODING)
        }

        val codec = MediaCodec.createDecoderByType(mime)
        codec.configure(format, null, null, 0)
        codec.start()

        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var outputDone = false
        var headerEmitted = false
        var accBuf = DoubleArray(CHUNK_FRAMES * channels)
        var accFrames = 0

        try {
            while (!outputDone) {
                if (!inputDone) {
                    val inIdx = codec.dequeueInputBuffer(10_000)
                    if (inIdx >= 0) {
                        val inBuf = codec.getInputBuffer(inIdx)!!
                        val sampleSize = extractor.readSampleData(inBuf, 0)
                        if (sampleSize < 0) {
                            codec.queueInputBuffer(inIdx, 0, 0, 0L, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            codec.queueInputBuffer(inIdx, 0, sampleSize, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }

                val outIdx = codec.dequeueOutputBuffer(info, 10_000)
                when {
                    outIdx == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED -> {
                        val outFmt = codec.outputFormat
                        if (outFmt.containsKey(MediaFormat.KEY_SAMPLE_RATE)) {
                            sampleRate = outFmt.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        }
                        if (outFmt.containsKey(MediaFormat.KEY_CHANNEL_COUNT)) {
                            channels = outFmt.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        }
                        if (outFmt.containsKey(MediaFormat.KEY_PCM_ENCODING)) {
                            pcmEncoding = outFmt.getInteger(MediaFormat.KEY_PCM_ENCODING)
                        }
                        if (!headerEmitted) {
                            accBuf = DoubleArray(CHUNK_FRAMES * channels)
                        }
                    }
                    outIdx >= 0 -> {
                        if (!headerEmitted) {
                            val estFrames = if (durationUs > 0) (durationUs * sampleRate) / 1_000_000L else 0L
                            onHeader(AudioHeader(sampleRate, channels, estFrames))
                            headerEmitted = true
                        }
                        val outBuf = codec.getOutputBuffer(outIdx)!!
                        if (info.size > 0) {
                            val chunk = ByteArray(info.size)
                            outBuf.position(info.offset)
                            outBuf.get(chunk)
                            val bb = ByteBuffer.wrap(chunk).order(ByteOrder.LITTLE_ENDIAN)

                            val bytesPerSample = when (pcmEncoding) {
                                AudioFormat.ENCODING_PCM_FLOAT -> 4
                                AudioFormat.ENCODING_PCM_32BIT -> 4
                                AudioFormat.ENCODING_PCM_24BIT_PACKED -> 3
                                else -> 2
                            }
                            val frameBytes = bytesPerSample * channels
                            val nFrames = info.size / frameBytes

                            for (f in 0 until nFrames) {
                                val baseOff = f * frameBytes
                                val dstOff = accFrames * channels
                                for (c in 0 until channels) {
                                    val p = baseOff + c * bytesPerSample
                                    accBuf[dstOff + c] = when (pcmEncoding) {
                                        AudioFormat.ENCODING_PCM_FLOAT -> bb.getFloat(p).toDouble()
                                        AudioFormat.ENCODING_PCM_32BIT -> bb.getInt(p) / 2147483648.0
                                        AudioFormat.ENCODING_PCM_24BIT_PACKED -> {
                                            val b0 = chunk[p].toInt() and 0xFF
                                            val b1 = chunk[p + 1].toInt() and 0xFF
                                            val b2 = chunk[p + 2].toInt()
                                            ((b2 shl 16) or (b1 shl 8) or b0) / 8388608.0
                                        }
                                        else -> bb.getShort(p).toInt() / 32768.0
                                    }
                                }
                                accFrames++
                                if (accFrames == CHUNK_FRAMES) {
                                    onChunk(accBuf, accFrames)
                                    accFrames = 0
                                }
                            }
                        }
                        codec.releaseOutputBuffer(outIdx, false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }
            if (accFrames > 0) {
                onChunk(accBuf, accFrames)
            }
        } finally {
            try { codec.stop() } catch (_: Exception) {}
            try { codec.release() } catch (_: Exception) {}
            try { extractor.release() } catch (_: Exception) {}
        }
    }
}
