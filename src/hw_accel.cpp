// ---------------------------------------------------------------------------
// hw_accel.cpp -- Runtime hardware acceleration implementation
// ---------------------------------------------------------------------------
#include "hw_accel.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <thread>
#include <vector>

#if defined(__x86_64__) || defined(_M_X64) || defined(__i386__) || defined(_M_IX86)
#include <immintrin.h>
#define F2D_X86 1
#else
#define F2D_X86 0
#endif

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#endif

// ===========================================================================
//  1. Minimal dynamic OpenCL 1.2 bindings (no SDK header/lib needed)
// ===========================================================================
namespace {

typedef int32_t  cl_int;
typedef uint32_t cl_uint;
typedef uint64_t cl_ulong;
typedef cl_ulong cl_bitfield;
typedef cl_bitfield cl_device_type;
typedef cl_bitfield cl_mem_flags;
typedef cl_bitfield cl_command_queue_properties;
typedef void* cl_platform_id;
typedef void* cl_device_id;
typedef void* cl_context;
typedef void* cl_command_queue;
typedef void* cl_mem;
typedef void* cl_program;
typedef void* cl_kernel;
typedef void* cl_event;

static constexpr cl_int         CL_SUCCESS               = 0;
static constexpr cl_device_type CL_DEVICE_TYPE_GPU       = (1ULL << 2);
static constexpr cl_uint        CL_DEVICE_NAME           = 0x102B;
static constexpr cl_uint        CL_DEVICE_VENDOR         = 0x102C;
static constexpr cl_uint        CL_DEVICE_EXTENSIONS     = 0x1030;
static constexpr cl_mem_flags   CL_MEM_READ_WRITE        = (1ULL << 0);
static constexpr cl_mem_flags   CL_MEM_WRITE_ONLY        = (1ULL << 1);
static constexpr cl_mem_flags   CL_MEM_READ_ONLY         = (1ULL << 2);
static constexpr cl_mem_flags   CL_MEM_COPY_HOST_PTR     = (1ULL << 5);

#ifdef _WIN32
#define CL_CALL __stdcall
#else
#define CL_CALL
#endif

typedef cl_int (CL_CALL *pfn_clGetPlatformIDs)(cl_uint, cl_platform_id*, cl_uint*);
typedef cl_int (CL_CALL *pfn_clGetDeviceIDs)(cl_platform_id, cl_device_type, cl_uint, cl_device_id*, cl_uint*);
typedef cl_int (CL_CALL *pfn_clGetDeviceInfo)(cl_device_id, cl_uint, size_t, void*, size_t*);
typedef cl_context (CL_CALL *pfn_clCreateContext)(const intptr_t*, cl_uint, const cl_device_id*, void*, void*, cl_int*);
typedef cl_command_queue (CL_CALL *pfn_clCreateCommandQueue)(cl_context, cl_device_id, cl_command_queue_properties, cl_int*);
typedef cl_program (CL_CALL *pfn_clCreateProgramWithSource)(cl_context, cl_uint, const char**, const size_t*, cl_int*);
typedef cl_int (CL_CALL *pfn_clBuildProgram)(cl_program, cl_uint, const cl_device_id*, const char*, void*, void*);
typedef cl_kernel (CL_CALL *pfn_clCreateKernel)(cl_program, const char*, cl_int*);
typedef cl_mem (CL_CALL *pfn_clCreateBuffer)(cl_context, cl_mem_flags, size_t, void*, cl_int*);
typedef cl_int (CL_CALL *pfn_clSetKernelArg)(cl_kernel, cl_uint, size_t, const void*);
typedef cl_int (CL_CALL *pfn_clEnqueueNDRangeKernel)(cl_command_queue, cl_kernel, cl_uint, const size_t*, const size_t*, const size_t*, cl_uint, const cl_event*, cl_event*);
typedef cl_int (CL_CALL *pfn_clEnqueueReadBuffer)(cl_command_queue, cl_mem, cl_uint, size_t, size_t, void*, cl_uint, const cl_event*, cl_event*);
typedef cl_int (CL_CALL *pfn_clFinish)(cl_command_queue);
typedef cl_int (CL_CALL *pfn_clReleaseMemObject)(cl_mem);
typedef cl_int (CL_CALL *pfn_clReleaseKernel)(cl_kernel);
typedef cl_int (CL_CALL *pfn_clReleaseProgram)(cl_program);
typedef cl_int (CL_CALL *pfn_clReleaseCommandQueue)(cl_command_queue);
typedef cl_int (CL_CALL *pfn_clReleaseContext)(cl_context);

static const char* kOpenClSource = R"CL(
#pragma OPENCL EXTENSION cl_khr_fp64 : enable
#pragma OPENCL FP_CONTRACT OFF

__kernel void resample_polyphase(
    __global const double* x,
    const long nIn,
    __global const double* c,
    const int L,
    const int M,
    const int T,
    const int D,
    __global double* y,
    const ulong total)
{
    ulong k = get_global_id(0);
    if (k >= total) return;
    long last = nIn > 0 ? (nIn - 1) : -1;
    long a = (long)k * (long)M + (long)D;
    int r = (int)(a % (long)L);
    long q = a / (long)L;
    long jlo = (q - last) > 0 ? (q - last) : 0;
    long jhi = ((long)T - 1) < q ? ((long)T - 1) : q;
    __global const double* cc = c + (ulong)r * (ulong)T;
    __global const double* xp = x + (q - jhi);
    double s = 0.0;
    for (long j = jhi; j >= jlo; --j) {
        s += cc[j] * xp[jhi - j];
    }
    y[k] = s;
}

__kernel void fir_interp_block(
    __global const double* xHist,
    const ulong nFrames,
    __global const double* coeffs,
    const int L,
    const int M,
    __global double* out)
{
    ulong gid = get_global_id(0);
    ulong total = nFrames * (ulong)L;
    if (gid >= total) return;
    ulong frame = gid / (ulong)L;
    int phase = (int)(gid % (ulong)L);
    __global const double* q = coeffs + (ulong)phase * (ulong)M;
    // xHist[(M-1) + frame] is newest sample h[0]; h[j] = xHist[(M-1) + frame - j]
    ulong base = (ulong)(M - 1) + frame;
    double s0 = 0.0, s1 = 0.0;
    int j = 0;
    for (; j + 3 < M; j += 4) {
        s0 += q[j]     * xHist[base - (ulong)j];
        s1 += q[j + 1] * xHist[base - (ulong)(j + 1)];
        s0 += q[j + 2] * xHist[base - (ulong)(j + 2)];
        s1 += q[j + 3] * xHist[base - (ulong)(j + 3)];
    }
    for (; j < M; ++j) s0 += q[j] * xHist[base - (ulong)j];
    out[gid] = s0 + s1;
}
)CL";

struct OpenClRuntime {
    bool ready = false;
    bool fp64 = false;
    std::string gpuName;
    std::string gpuVendor;
    std::mutex mu;

#ifdef _WIN32
    HMODULE dll = nullptr;
#endif
    pfn_clGetPlatformIDs           clGetPlatformIDs = nullptr;
    pfn_clGetDeviceIDs             clGetDeviceIDs = nullptr;
    pfn_clGetDeviceInfo            clGetDeviceInfo = nullptr;
    pfn_clCreateContext            clCreateContext = nullptr;
    pfn_clCreateCommandQueue       clCreateCommandQueue = nullptr;
    pfn_clCreateProgramWithSource  clCreateProgramWithSource = nullptr;
    pfn_clBuildProgram             clBuildProgram = nullptr;
    pfn_clCreateKernel             clCreateKernel = nullptr;
    pfn_clCreateBuffer             clCreateBuffer = nullptr;
    pfn_clSetKernelArg             clSetKernelArg = nullptr;
    pfn_clEnqueueNDRangeKernel     clEnqueueNDRangeKernel = nullptr;
    pfn_clEnqueueReadBuffer        clEnqueueReadBuffer = nullptr;
    pfn_clFinish                   clFinish = nullptr;
    pfn_clReleaseMemObject         clReleaseMemObject = nullptr;
    pfn_clReleaseKernel            clReleaseKernel = nullptr;
    pfn_clReleaseProgram           clReleaseProgram = nullptr;
    pfn_clReleaseCommandQueue      clReleaseCommandQueue = nullptr;
    pfn_clReleaseContext           clReleaseContext = nullptr;

    cl_device_id     dev = nullptr;
    cl_context       ctx = nullptr;
    cl_command_queue q   = nullptr;
    cl_program       prog = nullptr;
    cl_kernel        kResample = nullptr;
    cl_kernel        kFir = nullptr;

    void initOnce() {
#ifdef _WIN32
        dll = LoadLibraryA("OpenCL.dll");
        if (!dll) return;
        auto load = [&](const char* name) { return (void*)GetProcAddress(dll, name); };
        clGetPlatformIDs          = (pfn_clGetPlatformIDs)load("clGetPlatformIDs");
        clGetDeviceIDs            = (pfn_clGetDeviceIDs)load("clGetDeviceIDs");
        clGetDeviceInfo           = (pfn_clGetDeviceInfo)load("clGetDeviceInfo");
        clCreateContext           = (pfn_clCreateContext)load("clCreateContext");
        clCreateCommandQueue      = (pfn_clCreateCommandQueue)load("clCreateCommandQueue");
        clCreateProgramWithSource = (pfn_clCreateProgramWithSource)load("clCreateProgramWithSource");
        clBuildProgram            = (pfn_clBuildProgram)load("clBuildProgram");
        clCreateKernel            = (pfn_clCreateKernel)load("clCreateKernel");
        clCreateBuffer            = (pfn_clCreateBuffer)load("clCreateBuffer");
        clSetKernelArg            = (pfn_clSetKernelArg)load("clSetKernelArg");
        clEnqueueNDRangeKernel    = (pfn_clEnqueueNDRangeKernel)load("clEnqueueNDRangeKernel");
        clEnqueueReadBuffer       = (pfn_clEnqueueReadBuffer)load("clEnqueueReadBuffer");
        clFinish                  = (pfn_clFinish)load("clFinish");
        clReleaseMemObject        = (pfn_clReleaseMemObject)load("clReleaseMemObject");
        clReleaseKernel           = (pfn_clReleaseKernel)load("clReleaseKernel");
        clReleaseProgram          = (pfn_clReleaseProgram)load("clReleaseProgram");
        clReleaseCommandQueue     = (pfn_clReleaseCommandQueue)load("clReleaseCommandQueue");
        clReleaseContext          = (pfn_clReleaseContext)load("clReleaseContext");
        if (!clGetPlatformIDs || !clGetDeviceIDs || !clGetDeviceInfo || !clCreateContext ||
            !clCreateCommandQueue || !clCreateProgramWithSource || !clBuildProgram ||
            !clCreateKernel || !clCreateBuffer || !clSetKernelArg || !clEnqueueNDRangeKernel ||
            !clEnqueueReadBuffer || !clFinish || !clReleaseMemObject)
            return;

        cl_uint numPlat = 0;
        if (clGetPlatformIDs(0, nullptr, &numPlat) != CL_SUCCESS || numPlat == 0) return;
        std::vector<cl_platform_id> plats(numPlat);
        if (clGetPlatformIDs(numPlat, plats.data(), nullptr) != CL_SUCCESS) return;

        // Pick best GPU: prefer discrete NVIDIA/AMD with cl_khr_fp64
        cl_device_id bestDev = nullptr;
        int bestScore = -1;
        std::string bestName, bestVendor;
        bool bestFp64 = false;

        for (cl_platform_id p : plats) {
            cl_uint numDev = 0;
            if (clGetDeviceIDs(p, CL_DEVICE_TYPE_GPU, 0, nullptr, &numDev) != CL_SUCCESS || numDev == 0)
                continue;
            std::vector<cl_device_id> devs(numDev);
            if (clGetDeviceIDs(p, CL_DEVICE_TYPE_GPU, numDev, devs.data(), nullptr) != CL_SUCCESS)
                continue;
            for (cl_device_id d : devs) {
                char nameBuf[256] = {}, vendBuf[256] = {}, extBuf[4096] = {};
                clGetDeviceInfo(d, CL_DEVICE_NAME, sizeof(nameBuf) - 1, nameBuf, nullptr);
                clGetDeviceInfo(d, CL_DEVICE_VENDOR, sizeof(vendBuf) - 1, vendBuf, nullptr);
                clGetDeviceInfo(d, CL_DEVICE_EXTENSIONS, sizeof(extBuf) - 1, extBuf, nullptr);
                bool hasFp64 = (std::strstr(extBuf, "cl_khr_fp64") != nullptr);
                int score = hasFp64 ? 100 : 10;
                if (std::strstr(vendBuf, "NVIDIA") || std::strstr(vendBuf, "AMD") || std::strstr(vendBuf, "Advanced Micro"))
                    score += 50;
                if (score > bestScore) {
                    bestScore = score;
                    bestDev = d;
                    bestName = nameBuf;
                    bestVendor = vendBuf;
                    bestFp64 = hasFp64;
                }
            }
        }
        if (!bestDev) return;
        dev = bestDev;
        gpuName = bestName;
        gpuVendor = bestVendor;
        fp64 = bestFp64;
        if (!fp64) return;

        cl_int err = CL_SUCCESS;
        ctx = clCreateContext(nullptr, 1, &dev, nullptr, nullptr, &err);
        if (err != CL_SUCCESS || !ctx) return;
        q = clCreateCommandQueue(ctx, dev, 0, &err);
        if (err != CL_SUCCESS || !q) return;

        const char* srcPtr = kOpenClSource;
        size_t srcLen = std::strlen(kOpenClSource);
        prog = clCreateProgramWithSource(ctx, 1, &srcPtr, &srcLen, &err);
        if (err != CL_SUCCESS || !prog) return;
        err = clBuildProgram(prog, 1, &dev, "", nullptr, nullptr);
        if (err != CL_SUCCESS) return;

        kResample = clCreateKernel(prog, "resample_polyphase", &err);
        if (err != CL_SUCCESS || !kResample) return;
        kFir = clCreateKernel(prog, "fir_interp_block", &err);
        if (err != CL_SUCCESS || !kFir) return;

        ready = true;
#endif
    }
};

static OpenClRuntime& getOcl() {
    static OpenClRuntime rt;
    static std::once_flag once;
    std::call_once(once, [&]() { rt.initOnce(); });
    return rt;
}

} // namespace

// ===========================================================================
//  2. Capabilities probing
// ===========================================================================
const HwCaps& hwGetCaps() {
    static HwCaps caps;
    static std::once_flag once;
    std::call_once(once, [&]() {
#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
        __builtin_cpu_init();
        caps.avx2 = __builtin_cpu_supports("avx2") != 0;
        caps.fma3 = __builtin_cpu_supports("fma") != 0;
#endif
        unsigned hc = std::thread::hardware_concurrency();
        caps.cpuThreads = hc > 0 ? (int)hc : 1;

        OpenClRuntime& ocl = getOcl();
        caps.openclAvailable = ocl.ready;
        caps.openclFp64 = ocl.fp64;
        caps.gpuName = ocl.gpuName;
        caps.gpuVendor = ocl.gpuVendor;
    });
    return caps;
}

int hwEffectiveThreads(HwMode mode, int requestedThreads, int channels) {
    if (mode == HwMode::Off || channels <= 1) return 1;
    const int avail = hwGetCaps().cpuThreads;
    int t = (requestedThreads > 0) ? requestedThreads : avail;
    if (t < 1) t = 1;
    if (t > channels) t = channels;
    return t;
}

std::string hwSummary(HwMode mode, int requestedThreads) {
    if (mode == HwMode::Off) return "OFF (scalar 1T reference)";
    const HwCaps& c = hwGetCaps();
    std::string s;
    if (c.avx2) s += "AVX2";
    if (c.fma3) { if (!s.empty()) s += "+"; s += "FMA3"; }
    if (s.empty()) s = "Scalar";
    int t = (requestedThreads > 0) ? requestedThreads : c.cpuThreads;
    s += " + " + std::to_string(t) + "T";
    if ((mode == HwMode::Auto || mode == HwMode::Gpu) && c.openclAvailable && c.openclFp64) {
        s += " + OpenCL GPU (" + c.gpuName + ")";
    }
    return s;
}

void hwPrintInfo() {
    const HwCaps& c = hwGetCaps();
    std::printf("Hardware Acceleration Capabilities\n");
    std::printf("  CPU logical threads : %d\n", c.cpuThreads);
    std::printf("  CPU AVX2 SIMD       : %s\n", c.avx2 ? "YES" : "NO");
    std::printf("  CPU FMA3 (bit-exact): %s\n", c.fma3 ? "YES" : "NO");
    std::printf("  OpenCL GPU          : %s", c.openclAvailable ? "YES" : "NO");
    if (!c.gpuName.empty()) {
        std::printf(" (%s, fp64=%s)", c.gpuName.c_str(), c.openclFp64 ? "YES" : "NO");
    }
    std::printf("\n");
}

// ===========================================================================
//  3. AVX2 SIMD dot product (runtime-dispatched)
// ===========================================================================
#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
__attribute__((target("avx2,fma")))
static double dotAvx2Impl(const double* a, const double* b, int n) {
    __m256d acc0 = _mm256_setzero_pd();
    __m256d acc1 = _mm256_setzero_pd();
    int j = 0;
    for (; j + 7 < n; j += 8) {
        __m256d va0 = _mm256_loadu_pd(a + j);
        __m256d vb0 = _mm256_loadu_pd(b + j);
        acc0 = _mm256_fmadd_pd(va0, vb0, acc0);
        __m256d va1 = _mm256_loadu_pd(a + j + 4);
        __m256d vb1 = _mm256_loadu_pd(b + j + 4);
        acc1 = _mm256_fmadd_pd(va1, vb1, acc1);
    }
    for (; j + 3 < n; j += 4) {
        __m256d va = _mm256_loadu_pd(a + j);
        __m256d vb = _mm256_loadu_pd(b + j);
        acc0 = _mm256_fmadd_pd(va, vb, acc0);
    }
    __m256d sum = _mm256_add_pd(acc0, acc1);
    __m128d lo = _mm256_castpd256_pd128(sum);
    __m128d hi = _mm256_extractf128_pd(sum, 1);
    __m128d s2 = _mm_add_pd(lo, hi);
    double out = _mm_cvtsd_f64(s2) + _mm_cvtsd_f64(_mm_unpackhi_pd(s2, s2));
    for (; j < n; ++j) out += a[j] * b[j];
    return out;
}
#endif

double hwDotAvx2(const double* a, const double* b, int n) {
#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
    if (hwGetCaps().avx2 && hwGetCaps().fma3) {
        return dotAvx2Impl(a, b, n);
    }
#endif
    double s0 = 0.0, s1 = 0.0;
    int j = 0;
    for (; j + 3 < n; j += 4) {
        s0 += a[j] * b[j];
        s1 += a[j + 1] * b[j + 1];
        s0 += a[j + 2] * b[j + 2];
        s1 += a[j + 3] * b[j + 3];
    }
    for (; j < n; ++j) s0 += a[j] * b[j];
    return s0 + s1;
}

#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
__attribute__((target("avx2")))
static void firChannelBlockAvx2Impl(
    const double* __restrict pcmInterleaved, size_t startFrame, int n, int ch, int c,
    const double* __restrict coeffs, int L, int M, double* __restrict h,
    double* __restrict modF, int modN, double modGain, double* __restrict modE,
    const double* __restrict dithBuf, size_t dithSz, double dithAmp, size_t localDith,
    uint8_t* __restrict blk, size_t& bitPos, size_t kBlockBits,
    void* emitCtx, void (*emitBlock)(void*, const uint8_t*))
{
    for (int k = 0; k < n; ++k) {
        // push sample into delay line
        for (int j = M - 1; j > 0; --j) h[j] = h[j - 1];
        h[0] = pcmInterleaved[(startFrame + (size_t)k) * (size_t)ch + (size_t)c];

        for (int p = 0; p < L; ++p) {
            const double* q = coeffs + (size_t)p * (size_t)M;
            // Vectorized 4-wide multiply-then-add matching scalar s0/s1 parity lanes
            __m256d acc = _mm256_setzero_pd();
            int j = 0;
            for (; j + 3 < M; j += 4) {
                __m256d vq = _mm256_loadu_pd(q + j);
                __m256d vh = _mm256_loadu_pd(h + j);
                acc = _mm256_add_pd(acc, _mm256_mul_pd(vq, vh));
            }
            alignas(32) double tmp[4];
            _mm256_store_pd(tmp, acc);
            double s0 = tmp[0] + tmp[2];
            double s1 = tmp[1] + tmp[3];
            for (; j < M; ++j) s0 += q[j] * h[j];
            const double u = s0 + s1;

            double d = 0.0;
            if (dithAmp > 0.0) {
                d = dithBuf[localDith];
                if (++localDith == dithSz) localDith = 0;
            }
            double t = modGain * u + d;
            for (int m = 0; m < modN; ++m) t += modF[m] * modE[m];
            const int b = (t >= 0.0) ? 1 : 0;
            const double en = t - (double)(2 * b - 1);
            for (int m = modN - 1; m > 0; --m) modE[m] = modE[m - 1];
            modE[0] = en;

            if (b) blk[bitPos >> 3] |= (uint8_t)(1u << (bitPos & 7));
            if (++bitPos == kBlockBits) {
                emitBlock(emitCtx, blk);
                std::memset(blk, 0, kBlockBits >> 3);
                bitPos = 0;
            }
        }
    }
}
#endif

void hwFirChannelBlockAvx2(
    const double* pcmInterleaved, size_t startFrame, int n, int ch, int c,
    const double* coeffs, int L, int M, double* h,
    double* modF, int modN, double modGain, double* modE,
    const double* dithBuf, size_t dithSz, double dithAmp, size_t localDith,
    uint8_t* blk, size_t& bitPos, size_t kBlockBits,
    void* emitCtx, void (*emitBlock)(void*, const uint8_t*))
{
#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
    if (hwGetCaps().avx2) {
        firChannelBlockAvx2Impl(pcmInterleaved, startFrame, n, ch, c,
                                coeffs, L, M, h, modF, modN, modGain, modE,
                                dithBuf, dithSz, dithAmp, localDith,
                                blk, bitPos, kBlockBits, emitCtx, emitBlock);
        return;
    }
#endif
    for (int k = 0; k < n; ++k) {
        for (int j = M - 1; j > 0; --j) h[j] = h[j - 1];
        h[0] = pcmInterleaved[(startFrame + (size_t)k) * (size_t)ch + (size_t)c];
        for (int p = 0; p < L; ++p) {
            const double* q = coeffs + (size_t)p * (size_t)M;
            double s0 = 0.0, s1 = 0.0;
            int j = 0;
            for (; j + 3 < M; j += 4) {
                s0 += q[j] * h[j]; s1 += q[j + 1] * h[j + 1];
                s0 += q[j + 2] * h[j + 2]; s1 += q[j + 3] * h[j + 3];
            }
            for (; j < M; ++j) s0 += q[j] * h[j];
            const double u = s0 + s1;
            double d = 0.0;
            if (dithAmp > 0.0) { d = dithBuf[localDith]; if (++localDith == dithSz) localDith = 0; }
            double t = modGain * u + d;
            for (int m = 0; m < modN; ++m) t += modF[m] * modE[m];
            const int b = (t >= 0.0) ? 1 : 0;
            const double en = t - (double)(2 * b - 1);
            for (int m = modN - 1; m > 0; --m) modE[m] = modE[m - 1];
            modE[0] = en;
            if (b) blk[bitPos >> 3] |= (uint8_t)(1u << (bitPos & 7));
            if (++bitPos == kBlockBits) {
                emitBlock(emitCtx, blk);
                std::memset(blk, 0, kBlockBits >> 3);
                bitPos = 0;
            }
        }
    }
}

// ===========================================================================
//  4. Hardware FMA3 JM21 kernels (single-rounding, bit-exact with ARM64 fmadd)
// ===========================================================================
#if F2D_X86 && (defined(__GNUC__) || defined(__clang__))
__attribute__((target("fma")))
static inline double hfma(double a, double b, double c) {
    return _mm_cvtsd_f64(_mm_fmadd_sd(_mm_set_sd(a), _mm_set_sd(b), _mm_set_sd(c)));
}

__attribute__((target("fma")))
void hwJm21RunStagesFma3(
    int n, int kStages, int kOver,
    double* src, double* buf, double* out,
    double st[][3],
    double kBq9, double kBq10, double kBq11,
    double kBq12, double kBq13, double kBq14, double kBq15)
{
    for (int x8 = 0; x8 < kStages; ++x8) {
        const int thr = n << x8;
        for (int k = 0; k < thr; ++k) {
            buf[2 * k]     = src[k];
            buf[2 * k + 1] = 0.0;
        }
        double d1 = st[x8][0], Dm2 = st[x8][1], Dm1 = st[x8][2];
        double Aprev = 0.0;
        const int cnt = 2 * thr;
        for (int i = 0; i < cnt; ++i) {
            const double A = buf[i];
            const double u  = A * kBq14;
            const double d1k = hfma(d1, kBq15, Aprev * kBq14);
            const double d0  = hfma(d1k, kBq15, u);
            const double s   = d1k + d0;
            const double v1  = Dm2 * kBq9;
            const double v2  = hfma(Dm1, kBq10, v1);
            const double Dk  = hfma(s, kBq11, v2);
            const double o1  = Dk * kBq12;
            const double o2  = hfma(Dm1, kBq13, o1);
            buf[i] = hfma(Dm2, kBq12, o2);
            d1 = d1k; Dm2 = Dm1; Dm1 = Dk; Aprev = A;
        }
        st[x8][0] = d1; st[x8][1] = Dm2; st[x8][2] = Dm1;
        std::memcpy(src, buf, (size_t)cnt * sizeof(double));
    }
    const int total = n * kOver;
    std::memcpy(out, buf, (size_t)total * sizeof(double));
}

template <int TAPS>
__attribute__((target("fma")))
static void quantizeBlockTemplated(
    const double* __restrict inOut, int total,
    const double* __restrict A, const double* __restrict B,
    double d8, double* __restrict qs, uint8_t* __restrict packedOut)
{
    double s[TAPS];
    for (int i = 0; i < TAPS; ++i) s[i] = qs[i];
    double a[TAPS], b[TAPS];
    for (int i = 0; i < TAPS; ++i) { a[i] = A[i]; b[i] = B[i]; }

    int byteIdx = 0;
    for (int p = 0; p < total; p += 8) {
        const int m = (total - p) < 8 ? (total - p) : 8;
        uint8_t packed = 0;
        for (int k = 0; k < m; ++k) {
            const double tbl = inOut[p + k];
            double v = s[0] * a[0];
            for (int i = 1; i < TAPS - 1; ++i) v = hfma(s[i], a[i], v);
            v = hfma(tbl, d8, v);
            v = hfma(s[TAPS - 1], a[TAPS - 1], v);

            double u = s[0] * b[0];
            for (int i = 1; i < TAPS; ++i) u = hfma(s[i], b[i], u);

            const int bit = (v >= 0.0) ? 1 : 0;
            const double qq = (v < 0.0) ? 1.0 : -1.0;
            const double tot = (u + v) + qq;

            for (int i = TAPS - 1; i > 0; --i) s[i] = s[i - 1];
            s[0] = tot;
            if (bit) packed |= (uint8_t)(1u << (7 - k));
        }
        packedOut[byteIdx++] = packed;
    }
    for (int i = 0; i < TAPS; ++i) qs[i] = s[i];
}

__attribute__((target("fma")))
void hwJm21QuantizeFma3(
    const double* inOut, int total,
    const double* A, const double* B, int taps,
    double d8, double* qs, uint8_t* packedOut)
{
    if (taps == 8)      quantizeBlockTemplated<8>(inOut, total, A, B, d8, qs, packedOut);
    else if (taps == 6) quantizeBlockTemplated<6>(inOut, total, A, B, d8, qs, packedOut);
    else                quantizeBlockTemplated<4>(inOut, total, A, B, d8, qs, packedOut);
}
#else
void hwJm21RunStagesFma3(
    int, int, int, double*, double*, double*, double[][3],
    double, double, double, double, double, double, double) {}
void hwJm21QuantizeFma3(
    const double*, int, const double*, const double*, int, double, double*, uint8_t*) {}
#endif

// ===========================================================================
//  5. OpenCL GPU compute wrappers
// ===========================================================================
bool hwGpuResample(
    const double* x, size_t nIn,
    const double* coeffs, int L, int M, int T, int D,
    double* y, size_t total, int stride)
{
    OpenClRuntime& ocl = getOcl();
    if (!ocl.ready || !ocl.fp64 || nIn == 0 || total == 0) return false;
    std::lock_guard<std::mutex> lk(ocl.mu);

    cl_int err = CL_SUCCESS;
    cl_mem dX = ocl.clCreateBuffer(ocl.ctx, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR,
                                   nIn * sizeof(double), (void*)x, &err);
    if (err != CL_SUCCESS || !dX) return false;

    cl_mem dC = ocl.clCreateBuffer(ocl.ctx, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR,
                                   (size_t)L * (size_t)T * sizeof(double), (void*)coeffs, &err);
    if (err != CL_SUCCESS || !dC) { ocl.clReleaseMemObject(dX); return false; }

    cl_mem dY = ocl.clCreateBuffer(ocl.ctx, CL_MEM_WRITE_ONLY,
                                   total * sizeof(double), nullptr, &err);
    if (err != CL_SUCCESS || !dY) {
        ocl.clReleaseMemObject(dC); ocl.clReleaseMemObject(dX); return false;
    }

    int64_t nIn64 = (int64_t)nIn;
    uint64_t total64 = (uint64_t)total;
    err |= ocl.clSetKernelArg(ocl.kResample, 0, sizeof(cl_mem), &dX);
    err |= ocl.clSetKernelArg(ocl.kResample, 1, sizeof(int64_t), &nIn64);
    err |= ocl.clSetKernelArg(ocl.kResample, 2, sizeof(cl_mem), &dC);
    err |= ocl.clSetKernelArg(ocl.kResample, 3, sizeof(int), &L);
    err |= ocl.clSetKernelArg(ocl.kResample, 4, sizeof(int), &M);
    err |= ocl.clSetKernelArg(ocl.kResample, 5, sizeof(int), &T);
    err |= ocl.clSetKernelArg(ocl.kResample, 6, sizeof(int), &D);
    err |= ocl.clSetKernelArg(ocl.kResample, 7, sizeof(cl_mem), &dY);
    err |= ocl.clSetKernelArg(ocl.kResample, 8, sizeof(uint64_t), &total64);

    size_t gsize = ((total + 255) / 256) * 256;
    size_t lsize = 256;
    if (err == CL_SUCCESS) {
        err = ocl.clEnqueueNDRangeKernel(ocl.q, ocl.kResample, 1, nullptr, &gsize, &lsize, 0, nullptr, nullptr);
    }

    std::vector<double> tmp;
    double* dstPtr = y;
    if (stride != 1) {
        tmp.resize(total);
        dstPtr = tmp.data();
    }
    if (err == CL_SUCCESS) {
        err = ocl.clEnqueueReadBuffer(ocl.q, dY, 1 /*blocking*/, 0, total * sizeof(double), dstPtr, 0, nullptr, nullptr);
    }

    ocl.clReleaseMemObject(dY);
    ocl.clReleaseMemObject(dC);
    ocl.clReleaseMemObject(dX);
    if (err != CL_SUCCESS) return false;

    if (stride != 1) {
        for (size_t k = 0; k < total; ++k) y[k * (size_t)stride] = tmp[k];
    }
    return true;
}

bool hwGpuFirInterpolate(
    const double* xHist, size_t nFrames,
    const double* coeffs, int L, int M,
    double* out)
{
    OpenClRuntime& ocl = getOcl();
    if (!ocl.ready || !ocl.fp64 || nFrames == 0) return false;
    std::lock_guard<std::mutex> lk(ocl.mu);

    const size_t xLen = (size_t)(M - 1) + nFrames;
    const size_t total = nFrames * (size_t)L;
    cl_int err = CL_SUCCESS;

    cl_mem dX = ocl.clCreateBuffer(ocl.ctx, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR,
                                   xLen * sizeof(double), (void*)xHist, &err);
    if (err != CL_SUCCESS || !dX) return false;

    cl_mem dC = ocl.clCreateBuffer(ocl.ctx, CL_MEM_READ_ONLY | CL_MEM_COPY_HOST_PTR,
                                   (size_t)L * (size_t)M * sizeof(double), (void*)coeffs, &err);
    if (err != CL_SUCCESS || !dC) { ocl.clReleaseMemObject(dX); return false; }

    cl_mem dOut = ocl.clCreateBuffer(ocl.ctx, CL_MEM_WRITE_ONLY,
                                     total * sizeof(double), nullptr, &err);
    if (err != CL_SUCCESS || !dOut) {
        ocl.clReleaseMemObject(dC); ocl.clReleaseMemObject(dX); return false;
    }

    uint64_t nf64 = (uint64_t)nFrames;
    err |= ocl.clSetKernelArg(ocl.kFir, 0, sizeof(cl_mem), &dX);
    err |= ocl.clSetKernelArg(ocl.kFir, 1, sizeof(uint64_t), &nf64);
    err |= ocl.clSetKernelArg(ocl.kFir, 2, sizeof(cl_mem), &dC);
    err |= ocl.clSetKernelArg(ocl.kFir, 3, sizeof(int), &L);
    err |= ocl.clSetKernelArg(ocl.kFir, 4, sizeof(int), &M);
    err |= ocl.clSetKernelArg(ocl.kFir, 5, sizeof(cl_mem), &dOut);

    size_t gsize = ((total + 255) / 256) * 256;
    size_t lsize = 256;
    if (err == CL_SUCCESS) {
        err = ocl.clEnqueueNDRangeKernel(ocl.q, ocl.kFir, 1, nullptr, &gsize, &lsize, 0, nullptr, nullptr);
    }
    if (err == CL_SUCCESS) {
        err = ocl.clEnqueueReadBuffer(ocl.q, dOut, 1 /*blocking*/, 0, total * sizeof(double), out, 0, nullptr, nullptr);
    }

    ocl.clReleaseMemObject(dOut);
    ocl.clReleaseMemObject(dC);
    ocl.clReleaseMemObject(dX);
    return err == CL_SUCCESS;
}
