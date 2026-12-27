package com.miraling.alltodsd

import android.content.Context
import android.net.Uri
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import java.io.File
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt

data class ConvertOptions(
    val dsdRateMult: Int = 256,  // DSD256 recommended (DSD64 has audible noise floor)
    val useJm21: Boolean = true,
    val jm21Mode: Int = 0,       // 0 = 8 taps, 1 = 6 taps, 2 = 4 taps
    val hwAccel: Boolean = true  // ARM64 hardware Math.fma + multi-core channel parallelism
)

data class ConvertStats(
    val inRate: Int,
    val pcmRate: Int,
    val dsdRate: Int,
    val channels: Int,
    val frames: Long,
    val outBytes: Long,
    val audioSeconds: Double,
    val elapsedSeconds: Double,
    val hwInfo: String
)

/**
 * Streaming low-memory All To DSD DSP engine for Android:
 * - Constant < 15 MB heap usage even for long hi-res tracks at DSD256 / DSD512
 * - Streaming polyphase Kaiser-sinc resampler (ring buffer of T=32 frames)
 * - JM21 5-stage 2x zero-stuffing + biquad (32x) & 8/6/4-tap 1-bit noise shaper
 * - Uses java.lang.Math.fma (compiled to native ARM64 fmadd instruction on ART)
 * - Multi-core coroutine channel parallelism when hwAccel = true
 */
object DspCore {

    private const val BQ9  = -0.34248937610183422
    private const val BQ10 = -0.27017927898059091
    private const val BQ11 =  0.1643776559745414
    private const val BQ12 =  6.0156802007622421
    private const val BQ13 = 12.031360401524484
    private const val BQ14 =  0.22458342437552717
    private const val BQ15 = -0.10166630249789134

    private val JM_A0 = doubleArrayOf(
        0.80365231044305308, -5.2944845485449221, 14.974123863329551, -23.566583305754548,
        22.28874261804205, -12.667230388774531, 4.0052976502491759, -0.54351772971672307
    )
    private val JM_B0 = doubleArrayOf(
        7.1931457765999998, -22.686306858611161, 40.977858981271901, -46.36939574322227,
        33.663240226559381, -15.31356101838154, 3.991500436793876, -0.45648227028327693
    )
    private val JM_A1 = doubleArrayOf(
        0.816548258445458, -3.739348270553497, 6.876758658077048,
        -6.345865412531847, 2.937512250132895, -0.5455108751771455
    )
    private val JM_B1 = doubleArrayOf(
        5.1812493674, -11.25184316831121, 13.11002896796145,
        -8.64532602633286, 3.060285375712562, -0.4544891248228545
    )
    private val JM_A2 = doubleArrayOf(
        0.802319609916744, -2.100688172255984, 1.8589343651600601, -0.55437442828602768
    )
    private val JM_B2 = doubleArrayOf(
        3.1969667828000001, -3.8978846131775038, 2.1403520275566841, -0.44562557171397232
    )

    private fun hfma(a: Double, b: Double, c: Double, useHwFma: Boolean): Double {
        return if (useHwFma) Math.fma(a, b, c) else a * b + c
    }

    private fun besselI0(x: Double): Double {
        var s = 1.0
        var t = 1.0
        for (k in 1 until 80) {
            val r = x / (2.0 * k)
            t *= r * r
            s += t
            if (t < 1e-18 * s) break
        }
        return s
    }

    private fun gcd(a0: Int, b0: Int): Int {
        var a = a0
        var b = b0
        while (b != 0) {
            val t = a % b
            a = b
            b = t
        }
        return a
    }

    /**
     * Streaming rational polyphase resampler (constant O(T * ch) memory).
     */
    private class StreamingResampler(
        inRate: Int,
        outRate: Int,
        private val ch: Int,
        private val T: Int = 32
    ) {
        private val L: Int
        private val M: Int
        private val D: Int
        private val c: DoubleArray
        private val ring = DoubleArray(T * ch) // T must be power-of-2 (32)
        private val mask = T - 1
        private var nIn: Long = 0L
        private var k: Long = 0L

        init {
            val g = gcd(inRate, outRate)
            L = outRate / g
            M = inRate / g
            val n = L * T
            D = (n - 1) / 2
            val fce = min(0.96, L.toDouble() / M.toDouble())
            val center = (n - 1) * 0.5
            val beta = 9.0
            val i0b = besselI0(beta)
            val h = DoubleArray(n)
            for (m in 0 until n) {
                val t = fce * (m - center) / L.toDouble()
                val s = if (abs(t) < 1e-12) 1.0 else sin(PI * t) / (PI * t)
                val r = if (n > 1) (2.0 * m / (n - 1) - 1.0) else 0.0
                h[m] = s * (besselI0(beta * sqrt(max(0.0, 1.0 - r * r))) / i0b)
            }
            c = DoubleArray(n)
            for (r in 0 until L) {
                var sum = 0.0
                for (j in 0 until T) sum += h[r + j * L]
                if (abs(sum) > 1e-30) {
                    val inv = 1.0 / sum
                    for (j in 0 until T) c[r * T + j] = h[r + j * L] * inv
                } else {
                    c[r * T] = 1.0
                }
            }
        }

        private fun at(idx: Long, cIdx: Int): Double {
            val slot = (((idx % T) + T) % T).toInt()
            return ring[slot * ch + cIdx]
        }

        suspend fun push(
            inBuf: DoubleArray,
            inFrames: Int,
            emitBlockFrames: Int,
            onReady: suspend (DoubleArray, Int) -> Unit
        ) {
            val outBuf = DoubleArray(emitBlockFrames * ch)
            var outFrames = 0
            val ringArr = ring
            val cArr = c
            val chN = ch
            val tVal = T
            val tMask = mask
            val lLong = L.toLong()
            val mLong = M.toLong()
            val dLong = D.toLong()

            for (i in 0 until inFrames) {
                val slot = (nIn.toInt() and tMask) * chN
                val srcOff = i * chN
                for (ci in 0 until chN) ringArr[slot + ci] = inBuf[srcOff + ci]
                nIn++
                while (true) {
                    val a = k * mLong + dLong
                    val q = a / lLong
                    if (q >= nIn) break
                    val r = (a - q * lLong).toInt()
                    val cBase = r * tVal
                    val jhi = if (q < tVal - 1) q.toInt() else (tVal - 1)
                    val dst = outFrames * chN
                    if (chN == 2) {
                        var s0 = 0.0
                        var s1 = 0.0
                        var idx = (q - jhi).toInt()
                        var j = jhi
                        while (j >= 0) {
                            val w = cArr[cBase + j]
                            val rOff = (idx and tMask) shl 1
                            s0 += w * ringArr[rOff]
                            s1 += w * ringArr[rOff + 1]
                            idx++
                            j--
                        }
                        outBuf[dst] = s0
                        outBuf[dst + 1] = s1
                    } else {
                        for (ci in 0 until chN) {
                            var s = 0.0
                            var idx = (q - jhi).toInt()
                            var j = jhi
                            while (j >= 0) {
                                s += cArr[cBase + j] * ringArr[(idx and tMask) * chN + ci]
                                idx++
                                j--
                            }
                            outBuf[dst + ci] = s
                        }
                    }
                    outFrames++
                    k++
                    if (outFrames == emitBlockFrames) {
                        onReady(outBuf, outFrames)
                        outFrames = 0
                    }
                }
            }
            if (outFrames > 0) {
                onReady(outBuf, outFrames)
            }
        }

        suspend fun finish(
            emitBlockFrames: Int,
            onReady: suspend (DoubleArray, Int) -> Unit
        ) {
            if (nIn == 0L) return
            val aEnd = nIn * L.toLong() - D.toLong()
            val want = if (aEnd <= 0L) 0L else (aEnd / M.toLong()) + 1L
            val last = nIn - 1L
            val outBuf = DoubleArray(emitBlockFrames * ch)
            var outFrames = 0
            while (k < want) {
                val a = k * M.toLong() + D.toLong()
                val r = (a % L.toLong()).toInt()
                val q = a / L.toLong()
                val cBase = r * T
                val jlo = max(0L, q - last)
                val jhi = min((T - 1).toLong(), q)
                val dst = outFrames * ch
                for (ci in 0 until ch) {
                    var s = 0.0
                    var j = jhi
                    while (j >= jlo) {
                        s += c[cBase + j.toInt()] * at(q - j, ci)
                        j--
                    }
                    outBuf[dst + ci] = s
                }
                outFrames++
                k++
                if (outFrames == emitBlockFrames) {
                    onReady(outBuf, outFrames)
                    outFrames = 0
                }
            }
            if (outFrames > 0) {
                onReady(outBuf, outFrames)
            }
        }
    }

    private class Jm21Channel(mode: Int, private val useHwFma: Boolean) {
        val st = Array(5) { DoubleArray(3) }
        val qs = DoubleArray(8)
        val aCoeffs: DoubleArray
        val bCoeffs: DoubleArray
        val taps: Int
        val d8 = 16.0
        var buf = DoubleArray(0)
        var src = DoubleArray(0)

        init {
            when (mode) {
                1 -> { aCoeffs = JM_A1; bCoeffs = JM_B1; taps = 6 }
                2 -> { aCoeffs = JM_A2; bCoeffs = JM_B2; taps = 4 }
                else -> { aCoeffs = JM_A0; bCoeffs = JM_B0; taps = 8 }
            }
        }

        fun processBlock(input: DoubleArray, n: Int): ByteArray {
            val need = n * 32 + 64
            if (buf.size < need) buf = DoubleArray(need)
            if (src.size < need) src = DoubleArray(need)
            System.arraycopy(input, 0, src, 0, n)

            for (stage in 0 until 5) {
                val thr = n shl stage
                for (k in 0 until thr) {
                    buf[2 * k] = src[k]
                    buf[2 * k + 1] = 0.0
                }
                var d1 = st[stage][0]
                var dm2 = st[stage][1]
                var dm1 = st[stage][2]
                var aPrev = 0.0
                val cnt = 2 * thr
                if (useHwFma) {
                    for (i in 0 until cnt) {
                        val a = buf[i]
                        val u = a * BQ14
                        val d1k = Math.fma(d1, BQ15, aPrev * BQ14)
                        val d0 = Math.fma(d1k, BQ15, u)
                        val s = d1k + d0
                        val v2 = Math.fma(dm1, BQ10, dm2 * BQ9)
                        val dk = Math.fma(s, BQ11, v2)
                        val o2 = Math.fma(dm1, BQ13, dk * BQ12)
                        buf[i] = Math.fma(dm2, BQ12, o2)
                        d1 = d1k; dm2 = dm1; dm1 = dk; aPrev = a
                    }
                } else {
                    for (i in 0 until cnt) {
                        val a = buf[i]
                        val u = a * BQ14
                        val d1k = d1 * BQ15 + aPrev * BQ14
                        val d0 = d1k * BQ15 + u
                        val s = d1k + d0
                        val v2 = dm1 * BQ10 + dm2 * BQ9
                        val dk = s * BQ11 + v2
                        val o2 = dm1 * BQ13 + dk * BQ12
                        buf[i] = dm2 * BQ12 + o2
                        d1 = d1k; dm2 = dm1; dm1 = dk; aPrev = a
                    }
                }
                st[stage][0] = d1; st[stage][1] = dm2; st[stage][2] = dm1
                System.arraycopy(buf, 0, src, 0, cnt)
            }

            val total = n * 32
            val outBytes = ByteArray((total + 7) / 8)
            var bIdx = 0
            val a = aCoeffs
            val b = bCoeffs
            val t = taps
            if (useHwFma && t == 8) {
                // Fully register-unrolled 8-tap hardware FMA fast path (device default mode 0)
                var s0 = qs[0]; var s1 = qs[1]; var s2 = qs[2]; var s3 = qs[3]
                var s4 = qs[4]; var s5 = qs[5]; var s6 = qs[6]; var s7 = qs[7]
                val a0 = a[0]; val a1 = a[1]; val a2 = a[2]; val a3 = a[3]
                val a4 = a[4]; val a5 = a[5]; val a6 = a[6]; val a7 = a[7]
                val b0 = b[0]; val b1 = b[1]; val b2 = b[2]; val b3 = b[3]
                val b4 = b[4]; val b5 = b[5]; val b6 = b[6]; val b7 = b[7]
                var p = 0
                while (p < total) {
                    val m = min(8, total - p)
                    var packed = 0
                    for (k in 0 until m) {
                        val tbl = buf[p + k]
                        var v = s0 * a0
                        v = Math.fma(s1, a1, v); v = Math.fma(s2, a2, v); v = Math.fma(s3, a3, v)
                        v = Math.fma(s4, a4, v); v = Math.fma(s5, a5, v); v = Math.fma(s6, a6, v)
                        v = Math.fma(tbl, d8, v); v = Math.fma(s7, a7, v)

                        var u = s0 * b0
                        u = Math.fma(s1, b1, u); u = Math.fma(s2, b2, u); u = Math.fma(s3, b3, u)
                        u = Math.fma(s4, b4, u); u = Math.fma(s5, b5, u); u = Math.fma(s6, b6, u)
                        u = Math.fma(s7, b7, u)

                        val bit = if (v >= 0.0) 1 else 0
                        val qq = if (v < 0.0) 1.0 else -1.0
                        val tot = (u + v) + qq
                        s7 = s6; s6 = s5; s5 = s4; s4 = s3; s3 = s2; s2 = s1; s1 = s0; s0 = tot
                        if (bit != 0) packed = packed or (1 shl (7 - k))
                    }
                    outBytes[bIdx++] = packed.toByte()
                    p += 8
                }
                qs[0] = s0; qs[1] = s1; qs[2] = s2; qs[3] = s3
                qs[4] = s4; qs[5] = s5; qs[6] = s6; qs[7] = s7
            } else {
                var p = 0
                while (p < total) {
                    val m = min(8, total - p)
                    var packed = 0
                    for (k in 0 until m) {
                        val tbl = buf[p + k]
                        var v = qs[0] * a[0]
                        for (i in 1 until t - 1) v = hfma(qs[i], a[i], v, useHwFma)
                        v = hfma(tbl, d8, v, useHwFma)
                        v = hfma(qs[t - 1], a[t - 1], v, useHwFma)

                        var u = qs[0] * b[0]
                        for (i in 1 until t) u = hfma(qs[i], b[i], u, useHwFma)

                        val bit = if (v >= 0.0) 1 else 0
                        val qq = if (v < 0.0) 1.0 else -1.0
                        val tot = (u + v) + qq
                        for (i in t - 1 downTo 1) qs[i] = qs[i - 1]
                        qs[0] = tot
                        if (bit != 0) packed = packed or (1 shl (7 - k))
                    }
                    outBytes[bIdx++] = packed.toByte()
                    p += 8
                }
            }
            return outBytes
        }
    }

    private class FirChannel(private val L: Int, private val M: Int, cutoff: Double, beta: Double) {
        private val c = DoubleArray(L * M)
        private val h = DoubleArray(M)
        private val f = DoubleArray(4)
        private val e = DoubleArray(4)
        private val gain = -0.707946

        init {
            val n = L * M
            val center = (n - 1) * 0.5
            val i0b = besselI0(beta)
            val hh = DoubleArray(n)
            var sum = 0.0
            for (k in 0 until n) {
                val t = cutoff * (k - center) / L.toDouble()
                val s = if (abs(t) < 1e-12) 1.0 else sin(PI * t) / (PI * t)
                val r = if (n > 1) (2.0 * k / (n - 1) - 1.0) else 0.0
                val w = besselI0(beta * sqrt(max(0.0, 1.0 - r * r))) / i0b
                hh[k] = s * w
                sum += s * w
            }
            if (abs(sum) > 1e-30) {
                val g = L.toDouble() / sum
                for (k in 0 until n) hh[k] *= g
            }
            for (p in 0 until L) {
                for (j in 0 until M) c[p * M + j] = hh[p + j * L]
            }
            var binom = 1.0
            val leak = 0.60
            for (j in 1..4) {
                binom = binom * (4 - j + 1) / j
                f[j - 1] = (if ((j and 1) != 0) 1.0 else -1.0) * binom * leak.pow(j)
            }
        }

        fun processBlock(
            pcm: DoubleArray, startFrame: Int, n: Int, ch: Int, chIdx: Int,
            dithBuf: DoubleArray, baseDithPos: Int
        ): ByteArray {
            val totalBits = n * L
            val outBytes = ByteArray((totalBits + 7) / 8)
            var bitIdx = 0
            var dPos = baseDithPos
            val dLen = dithBuf.size

            for (k in 0 until n) {
                for (j in M - 1 downTo 1) h[j] = h[j - 1]
                h[0] = pcm[(startFrame + k) * ch + chIdx]
                for (p in 0 until L) {
                    val base = p * M
                    var s0 = 0.0
                    var s1 = 0.0
                    var j = 0
                    while (j + 3 < M) {
                        s0 += c[base + j] * h[j]
                        s1 += c[base + j + 1] * h[j + 1]
                        s0 += c[base + j + 2] * h[j + 2]
                        s1 += c[base + j + 3] * h[j + 3]
                        j += 4
                    }
                    while (j < M) { s0 += c[base + j] * h[j]; j++ }
                    val u = s0 + s1
                    val d = dithBuf[dPos]
                    if (++dPos == dLen) dPos = 0

                    var t = gain * u + d
                    t += f[0] * e[0] + f[1] * e[1] + f[2] * e[2] + f[3] * e[3]
                    val b = if (t >= 0.0) 1 else 0
                    val en = t - (2 * b - 1).toDouble()
                    e[3] = e[2]; e[2] = e[1]; e[1] = e[0]; e[0] = en

                    if (b != 0) {
                        val bytePos = bitIdx ushr 3
                        outBytes[bytePos] = (outBytes[bytePos].toInt() or (1 shl (bitIdx and 7))).toByte()
                    }
                    bitIdx++
                }
            }
            return outBytes
        }
    }

    private fun buildDitherBuffer(): DoubleArray {
        val len = 1 shl 18
        val buf = DoubleArray(len)
        var seed = 0x2545f491u
        fun rnd(): Double {
            seed = seed xor (seed shl 13)
            seed = seed xor (seed shr 17)
            seed = seed xor (seed shl 5)
            return (seed % 2000001u).toDouble() * (1.0 / 2000001.0) - 0.5
        }
        var mean = 0.0
        for (i in 0 until len) {
            val v = 0.10 * (rnd() + rnd())
            buf[i] = v
            mean += v
        }
        mean /= len.toDouble()
        for (i in 0 until len) buf[i] -= mean
        return buf
    }

    private fun planFirRate(inRate: Int, reqL: Int): Pair<Int, Int> {
        val base = 44100
        var bestT = 0
        for (t in 0 until 8) {
            val div = 1 shl t
            if (reqL % div != 0) continue
            val l2 = reqL / div
            if (l2 < 64) break
            val rate = base shl t
            if (rate > inRate && t > 0) continue
            bestT = t
        }
        return Pair(base shl bestT, reqL shr bestT)
    }

    suspend fun convertStreaming(
        context: Context?,
        uri: Uri?,
        file: File?,
        displayName: String,
        outFile: File,
        opt: ConvertOptions,
        onProgress: (Float, String) -> Unit
    ): ConvertStats {
        val t0 = System.nanoTime()
        val cores = Runtime.getRuntime().availableProcessors()

        var inRate = 0
        var targetPcmRate = 0
        var L = 32
        var actualDsdRate = 0
        var ch = 2
        var estInFrames = 0L
        var inFramesSeen = 0L
        var pcmFramesProcessed = 0L

        var writer: DsfWriter? = null
        var resampler: StreamingResampler? = null
        var jmChannels: Array<Jm21Channel>? = null
        var firChannels: Array<FirChannel>? = null
        var dithBuf: DoubleArray? = null
        var dithPos = 0
        var blk: Array<ByteArray>? = null
        var bytePos: IntArray? = null
        var lastUiMs = 0L

        val kDspBlk = 2048 // small bounded working block: 2048 * 32 * 8B = 512 KB/ch!

        val consumePcmBlock: suspend (DoubleArray, Int) -> Unit = { buf, n ->
            if (n > 0) {
                val w = writer!!
                val bArr = blk!!
                val bPos = bytePos!!
                var offset = 0
                while (offset < n) {
                    val take = min(kDspBlk, n - offset)
                    val packedPerCh: List<ByteArray> = if (opt.useJm21) {
                        val jms = jmChannels!!
                        if (opt.hwAccel && ch >= 2) {
                            coroutineScope {
                                (0 until ch).map { c ->
                                    async(Dispatchers.Default) {
                                        val slice = DoubleArray(take) { k -> buf[(offset + k) * ch + c] }
                                        jms[c].processBlock(slice, take)
                                    }
                                }.awaitAll()
                            }
                        } else {
                            (0 until ch).map { c ->
                                val slice = DoubleArray(take) { k -> buf[(offset + k) * ch + c] }
                                jms[c].processBlock(slice, take)
                            }
                        }
                    } else {
                        val firs = firChannels!!
                        val dBuf = dithBuf!!
                        val curDith = dithPos
                        val res = if (opt.hwAccel && ch >= 2) {
                            coroutineScope {
                                (0 until ch).map { c ->
                                    async(Dispatchers.Default) {
                                        firs[c].processBlock(buf, offset, take, ch, c, dBuf, curDith)
                                    }
                                }.awaitAll()
                            }
                        } else {
                            (0 until ch).map { c ->
                                firs[c].processBlock(buf, offset, take, ch, c, dBuf, curDith)
                            }
                        }
                        dithPos = ((curDith.toLong() + take.toLong() * L.toLong()) % dBuf.size.toLong()).toInt()
                        res
                    }

                    val nBytes = packedPerCh[0].size
                    for (b in 0 until nBytes) {
                        for (c in 0 until ch) {
                            bArr[c][bPos[c]++] = packedPerCh[c][b]
                            if (bPos[c] == 4096) {
                                w.writeBlock(bArr[c])
                                bArr[c].fill(0)
                                bPos[c] = 0
                            }
                        }
                    }
                    offset += take
                    pcmFramesProcessed += take.toLong()
                }
            }
        }

        try {
            val onHeader: suspend (AudioHeader) -> Unit = { hdr ->
                inRate = hdr.sampleRate
                ch = hdr.channels
                estInFrames = hdr.estimatedFrames

                if (opt.useJm21) {
                    var level = 0
                    var v = 64
                    while (v < opt.dsdRateMult && level < 3) { v = v shl 1; level++ }
                    actualDsdRate = 2822400 shl level
                    L = 32
                    targetPcmRate = actualDsdRate / 32
                } else {
                    val planned = planFirRate(inRate, opt.dsdRateMult)
                    targetPcmRate = planned.first
                    L = planned.second
                    actualDsdRate = targetPcmRate * L
                }

                if (inRate != targetPcmRate) {
                    resampler = StreamingResampler(inRate, targetPcmRate, ch, 32)
                }
                if (opt.useJm21) {
                    jmChannels = Array(ch) { Jm21Channel(opt.jm21Mode, opt.hwAccel) }
                } else {
                    firChannels = Array(ch) { FirChannel(L, 16, 0.90, 9.0) }
                    dithBuf = buildDitherBuffer()
                }
                blk = Array(ch) { ByteArray(4096) }
                bytePos = IntArray(ch)
                writer = DsfWriter(outFile, ch, actualDsdRate)
                onProgress(0.02f, "开始流式转换 → DSD${opt.dsdRateMult}…")
            }

            val onChunk: suspend (DoubleArray, Int) -> Unit = { chunk, nFrames ->
                inFramesSeen += nFrames.toLong()
                val rs = resampler
                if (rs != null) {
                    rs.push(chunk, nFrames, kDspBlk, consumePcmBlock)
                } else {
                    consumePcmBlock(chunk, nFrames)
                }
                val now = System.currentTimeMillis()
                if (now - lastUiMs >= 120L) {
                    lastUiMs = now
                    val p = if (estInFrames > 0L) {
                        min(0.98f, (inFramesSeen.toFloat() / estInFrames.toFloat()))
                    } else {
                        0.5f
                    }
                    val stage = if (opt.useJm21) "JM21 DSD${opt.dsdRateMult} 炼金中" else "FIR DSD${opt.dsdRateMult} 升频中"
                    onProgress(p, "$stage… ${(p * 100).toInt()}%")
                }
            }

            if (file != null) {
                AudioDecoder.streamDecodeFile(file, onHeader, onChunk)
            } else {
                AudioDecoder.streamDecode(context!!, uri!!, displayName, onHeader, onChunk)
            }

            resampler?.finish(kDspBlk, consumePcmBlock)

            val w = writer ?: throw IllegalStateException("未能解码出任何音频帧")
            val bArr = blk!!
            val bPos = bytePos!!
            for (c in 0 until ch) {
                if (bPos[c] > 0) w.writeBlock(bArr[c])
            }
            w.finish(pcmFramesProcessed * L.toLong())
        } catch (t: Throwable) {
            writer?.closeQuietly()
            throw t
        }

        val elapsed = (System.nanoTime() - t0) / 1e9
        val hwDesc = if (opt.hwAccel) {
            "ARM64 硬件 FMA + ${min(cores, max(1, ch))} 核并行 (流式低内存)"
        } else {
            "标准单线程模式 (流式低内存)"
        }
        onProgress(1.0f, "炼制完成")
        return ConvertStats(
            inRate = inRate,
            pcmRate = targetPcmRate,
            dsdRate = actualDsdRate,
            channels = ch,
            frames = pcmFramesProcessed,
            outBytes = outFile.length(),
            audioSeconds = if (targetPcmRate > 0) pcmFramesProcessed.toDouble() / targetPcmRate.toDouble() else 0.0,
            elapsedSeconds = elapsed,
            hwInfo = hwDesc
        )
    }
}
