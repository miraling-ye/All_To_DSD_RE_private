package com.miraling.alltodsd

import android.content.Context
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.net.Uri
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.min
import kotlin.math.pow

data class PcmAudio(
    val samples: DoubleArray, // interleaved [-1.0, 1.0]
    val sampleRate: Int,
    val channels: Int
)

/**
 * Multi-format Android audio decoder:
 * 1. Direct lossless WAV parser (8/16/24/32-bit PCM & 32-bit IEEE float)
 * 2. Android hardware MediaExtractor + MediaCodec fallback (FLAC, MP3, M4A/AAC, OGG, OPUS, ...)
 */
object AudioDecoder {

    fun decode(context: Context, uri: Uri, displayName: String): PcmAudio {
        val ext = displayName.substringAfterLast('.', "").lowercase()
        if (ext == "wav" || ext == "wave") {
            try {
                context.contentResolver.openInputStream(uri)?.use { ins ->
                    val bytes = ins.readBytes()
                    decodeWav(bytes)?.let { return it }
                }
            } catch (_: Exception) {
                // Fall back to MediaCodec
            }
        }
        return decodeViaMediaCodec(context, uri)
    }

    private fun decodeWav(buf: ByteArray): PcmAudio? {
        if (buf.size < 44) return null
        if (String(buf, 0, 4, Charsets.US_ASCII) != "RIFF" ||
            String(buf, 8, 4, Charsets.US_ASCII) != "WAVE") return null

        val bb = ByteBuffer.wrap(buf).order(ByteOrder.LITTLE_ENDIAN)
        var pos = 12
        var fmt = 0
        var ch = 0
        var rate = 0
        var bits = 0
        var dataPos = -1
        var dataLen = 0

        while (pos + 8 <= buf.size) {
            val id = String(buf, pos, 4, Charsets.US_ASCII)
            val sz = bb.getInt(pos + 4)
            val body = pos + 8
            if (body > buf.size) break
            if (id == "fmt " && body + 16 <= buf.size) {
                fmt = bb.getShort(body).toInt() and 0xFFFF
                ch = bb.getShort(body + 2).toInt() and 0xFFFF
                rate = bb.getInt(body + 4)
                bits = bb.getShort(body + 14).toInt() and 0xFFFF
                if (fmt == 0xFFFE && body + 26 <= buf.size) {
                    fmt = bb.getShort(body + 24).toInt() and 0xFFFF
                }
            } else if (id == "data") {
                dataPos = body
                dataLen = min(sz, buf.size - body)
            }
            pos = body + sz + (sz and 1)
        }
        if (dataPos < 0 || ch <= 0 || rate <= 0 || bits <= 0 || (bits and 7) != 0) return null

        val bps = bits / 8
        val frameBytes = bps * ch
        val frames = dataLen / frameBytes
        val out = DoubleArray(frames * ch)
        val norm = if (fmt == 3) 1.0 else 2.0.pow(-(bits - 1))

        for (i in 0 until frames * ch) {
            val p = dataPos + i * bps
            out[i] = when {
                fmt == 3 && bits == 32 -> bb.getFloat(p).toDouble()
                fmt == 3 && bits == 64 -> bb.getDouble(p)
                bits == 8 -> ((buf[p].toInt() and 0xFF) - 128) * norm
                bits == 16 -> bb.getShort(p).toInt() * norm
                bits == 24 -> {
                    val b0 = buf[p].toInt() and 0xFF
                    val b1 = buf[p + 1].toInt() and 0xFF
                    val b2 = buf[p + 2].toInt() // sign-extended
                    ((b2 shl 16) or (b1 shl 8) or b0) * norm
                }
                bits == 32 -> bb.getInt(p) * norm
                else -> 0.0
            }
        }
        return PcmAudio(out, rate, ch)
    }

    private fun decodeViaMediaCodec(context: Context, uri: Uri): PcmAudio {
        val extractor = MediaExtractor()
        extractor.setDataSource(context, uri, null)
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

        val codec = MediaCodec.createDecoderByType(mime)
        codec.configure(format, null, null, 0)
        codec.start()

        val pcmStream = ByteArrayOutputStream(1 shl 20)
        val info = MediaCodec.BufferInfo()
        var inputDone = false
        var outputDone = false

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
                    }
                    outIdx >= 0 -> {
                        val outBuf = codec.getOutputBuffer(outIdx)!!
                        if (info.size > 0) {
                            val chunk = ByteArray(info.size)
                            outBuf.position(info.offset)
                            outBuf.get(chunk)
                            pcmStream.write(chunk)
                        }
                        codec.releaseOutputBuffer(outIdx, false)
                        if ((info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0) {
                            outputDone = true
                        }
                    }
                }
            }
        } finally {
            codec.stop()
            codec.release()
            extractor.release()
        }

        val raw = pcmStream.toByteArray()
        val nSamples = raw.size / 2
        val bb = ByteBuffer.wrap(raw).order(ByteOrder.LITTLE_ENDIAN)
        val samples = DoubleArray(nSamples)
        val scale = 1.0 / 32768.0
        for (i in 0 until nSamples) {
            samples[i] = bb.getShort(i * 2).toInt() * scale
        }
        return PcmAudio(samples, sampleRate, channels)
    }
}
