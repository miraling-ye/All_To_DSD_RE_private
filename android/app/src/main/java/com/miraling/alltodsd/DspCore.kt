package com.miraling.alltodsd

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
    val dsdRateMult: Int = 64,   // 64 / 128 / 256 / 512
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
 * Full Kotlin port of All To DSD DSP engine:
 * - JM21 5-stage 2x zero-stuffing + biquad (32x) & 8/6/4-tap 1-bit noise shaper
 * - Uses java.lang.Math.fma (compiled to native ARM64 fmadd instruction on ART)
 * - Generic Kaiser-sinc polyphase FIR interpolator + leaky NTF modulator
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

    private inline fun hfma(a: Double, b: Double, c: Double, useHwFma: Boolean): Double {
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
                for (i in 0 until cnt) {
                    val a = buf[i]
                    val u = a * BQ14
                    val d1k = hfma(d1, BQ15, aPrev * BQ14, useHwFma)
                    val d0 = hfma(d1k, BQ15, u, useHwFma)
                    val s = d1k + d0
                    val v1 = dm2 * BQ9
                    val v2 = hfma(dm1, BQ10, v1, useHwFma)
                    val dk = hfma(s, BQ11, v2, useHwFma)
                    val o1 = dk * BQ12
                    val o2 = hfma(dm1, BQ13, o1, useHwFma)
                    buf[i] = hfma(dm2, BQ12, o2, useHwFma)
                    d1 = d1k; dm2 = dm1; dm1 = dk; aPrev = a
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
            // 4th-order leaky NTF taps (leak = 0.60)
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

    private suspend fun resamplePcm(
        pcm: PcmAudio, outRate: Int, parallel: Boolean
    ): PcmAudio {
        if (pcm.sampleRate == outRate) return pcm
        val g = gcd(pcm.sampleRate, outRate)
        val L = outRate / g
        val M = pcm.sampleRate / g
        val T = 32
        val N = L * T
        val D = (N - 1) / 2
        val fce = min(0.96, L.toDouble() / M.toDouble())
        val center = (N - 1) * 0.5
        val beta = 9.0
        val i0b = besselI0(beta)
        val h = DoubleArray(N)
        for (m in 0 until N) {
            val t = fce * (m - center) / L.toDouble()
            val s = if (abs(t) < 1e-12) 1.0 else sin(PI * t) / (PI * t)
            val r = if (N > 1) (2.0 * m / (N - 1) - 1.0) else 0.0
            h[m] = s * (besselI0(beta * sqrt(max(0.0, 1.0 - r * r))) / i0b)
        }
        val c = DoubleArray(N)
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

        val ch = pcm.channels
        val nIn = pcm.samples.size / ch
        val aEnd = nIn.toLong() * L.toLong() - D.toLong()
        val nOut = if (aEnd <= 0L) 0 else ((aEnd / M.toLong()) + 1L).toInt()
        val res = DoubleArray(nOut * ch)
        val last = nIn.toLong() - 1L

        val runChannel: (Int) -> Unit = { chIdx ->
            val mono = DoubleArray(nIn) { pcm.samples[it * ch + chIdx] }
            for (k in 0 until nOut) {
                val a = k.toLong() * M.toLong() + D.toLong()
                val r = (a % L).toInt()
                val q = a / L
                val jlo = max(0L, q - last)
                val jhi = min((T - 1).toLong(), q)
                val cBase = r * T
                val xBase = (q - jhi).toInt()
                var s = 0.0
                var j = jhi
                while (j >= jlo) {
                    s += c[cBase + j.toInt()] * mono[xBase + (jhi - j).toInt()]
                    j--
                }
                res[k * ch + chIdx] = s
            }
        }

        if (parallel && ch >= 2) {
            coroutineScope {
                (0 until ch).map { chIdx -> async(Dispatchers.Default) { runChannel(chIdx) } }.awaitAll()
            }
        } else {
            for (chIdx in 0 until ch) runChannel(chIdx)
        }
        return PcmAudio(res, outRate, ch)
    }

    private fun buildDitherBuffer(): DoubleArray {
        val len = 1 shl 18 // 262144 cyclic samples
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

    suspend fun convert(
        pcmIn: PcmAudio,
        outFile: File,
        opt: ConvertOptions,
        onProgress: (Float, String) -> Unit
    ): ConvertStats {
        val t0 = System.nanoTime()
        val ch = pcmIn.channels
        val cores = Runtime.getRuntime().availableProcessors()
        val hwDesc = if (opt.hwAccel) {
            "ARM64 硬件 FMA + ${min(cores, max(1, ch))} 核并行"
        } else {
            "标准单线程模式"
        }

        var level = 0
        var v = 64
        while (v < opt.dsdRateMult && level < 3) { v = v shl 1; level++ }
        val dsdRate = 2822400 shl level
        val L = if (opt.useJm21) 32 else opt.dsdRateMult
        val targetPcmRate = if (opt.useJm21) {
            dsdRate / 32
        } else {
            // Plan 44.1kHz base rate
            44100
        }

        val pcm = if (pcmIn.sampleRate != targetPcmRate) {
            onProgress(0.05f, "正在重采样 ${pcmIn.sampleRate} Hz → $targetPcmRate Hz…")
            resamplePcm(pcmIn, targetPcmRate, opt.hwAccel)
        } else {
            pcmIn
        }

        val frames = pcm.samples.size / ch
        val actualDsdRate = pcm.sampleRate * L
        val dsdSamplesPerCh = frames.toLong() * L.toLong()

        val writer = DsfWriter(outFile, ch, actualDsdRate, bitOrderMsbFirst = opt.useJm21)
        val blk = Array(ch) { ByteArray(4096) }
        val bytePos = IntArray(ch)
        val kBlk = 4096

        try {
            if (opt.useJm21) {
                val coresCh = Array(ch) { Jm21Channel(opt.jm21Mode, opt.hwAccel) }
                var i = 0
                while (i < frames) {
                    val n = min(kBlk, frames - i)
                    val packedPerCh: List<ByteArray> = if (opt.hwAccel && ch >= 2) {
                        coroutineScope {
                            (0 until ch).map { c ->
                                async(Dispatchers.Default) {
                                    val slice = DoubleArray(n) { k -> pcm.samples[(i + k) * ch + c] }
                                    coresCh[c].processBlock(slice, n)
                                }
                            }.awaitAll()
                        }
                    } else {
                        (0 until ch).map { c ->
                            val slice = DoubleArray(n) { k -> pcm.samples[(i + k) * ch + c] }
                            coresCh[c].processBlock(slice, n)
                        }
                    }
                    val nBytes = packedPerCh[0].size
                    for (b in 0 until nBytes) {
                        for (c in 0 until ch) {
                            blk[c][bytePos[c]++] = packedPerCh[c][b]
                            if (bytePos[c] == 4096) {
                                writer.writeBlock(blk[c])
                                blk[c].fill(0)
                                bytePos[c] = 0
                            }
                        }
                    }
                    i += n
                    val prog = 0.10f + 0.88f * (i.toFloat() / max(1, frames).toFloat())
                    onProgress(prog, "JM21 声音炼金中… ${(prog * 100).toInt()}%")
                }
            } else {
                val firCh = Array(ch) { FirChannel(L, 16, 0.90, 9.0) }
                val dithBuf = buildDitherBuffer()
                var dithPos = 0
                var i = 0
                while (i < frames) {
                    val n = min(kBlk, frames - i)
                    val curDith = dithPos
                    val packedPerCh: List<ByteArray> = if (opt.hwAccel && ch >= 2) {
                        coroutineScope {
                            (0 until ch).map { c ->
                                async(Dispatchers.Default) {
                                    firCh[c].processBlock(pcm.samples, i, n, ch, c, dithBuf, curDith)
                                }
                            }.awaitAll()
                        }
                    } else {
                        (0 until ch).map { c ->
                            firCh[c].processBlock(pcm.samples, i, n, ch, c, dithBuf, curDith)
                        }
                    }
                    dithPos = ((curDith.toLong() + n.toLong() * L.toLong()) % dithBuf.size.toLong()).toInt()
                    val nBytes = packedPerCh[0].size
                    for (b in 0 until nBytes) {
                        for (c in 0 until ch) {
                            blk[c][bytePos[c]++] = packedPerCh[c][b]
                            if (bytePos[c] == 4096) {
                                writer.writeBlock(blk[c])
                                blk[c].fill(0)
                                bytePos[c] = 0
                            }
                        }
                    }
                    i += n
                    val prog = 0.10f + 0.88f * (i.toFloat() / max(1, frames).toFloat())
                    onProgress(prog, "FIR 升频转换中… ${(prog * 100).toInt()}%")
                }
            }

            for (c in 0 until ch) {
                if (bytePos[c] > 0) writer.writeBlock(blk[c])
            }
            writer.finish(dsdSamplesPerCh)
        } catch (t: Throwable) {
            writer.closeQuietly()
            throw t
        }

        val elapsed = (System.nanoTime() - t0) / 1e9
        onProgress(1.0f, "炼制完成")
        return ConvertStats(
            inRate = pcmIn.sampleRate,
            pcmRate = pcm.sampleRate,
            dsdRate = actualDsdRate,
            channels = ch,
            frames = frames.toLong(),
            outBytes = outFile.length(),
            audioSeconds = frames.toDouble() / pcm.sampleRate.toDouble(),
            elapsedSeconds = elapsed,
            hwInfo = hwDesc
        )
    }
}
