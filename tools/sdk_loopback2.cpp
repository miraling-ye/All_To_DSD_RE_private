// sdk_loopback2.cpp -- does WASAPI loopback capture work at all on this host?
//
// sdk_loopback.exe opened a render endpoint with AUDCLNT_STREAMFLAGS_LOOPBACK,
// got S_OK from Initialize, and then got E_NOINTERFACE from
// QueryInterface(IAudioCaptureClient) on all six active render endpoints --
// including NVIDIA HDMI and VoiceMeeter, which support loopback everywhere
// else.  A system-wide E_NOINTERFACE is not a per-driver story, so the next
// hypothesis has to be tested rather than argued about.
//
// The obvious one: a loopback stream only carries data while some other client
// is actually rendering to that endpoint.  If nothing is playing, maybe the
// engine hands back a plain render client with no capture interface.  This
// tool removes the guess entirely by opening BOTH clients on the SAME endpoint
// in one process: a renderer that pushes a real 440 Hz sine, and a loopback
// capturer next to it.  It then reports the peak sample the capturer saw.
//
//   peak > 0  -> loopback works, the earlier E_NOINTERFACE was about having
//                nothing to capture (or about timing, which this also rules out)
//   peak == 0 and QI failed -> loopback genuinely unavailable here
//
// Build: cl /nologo /EHsc /W3 sdk_loopback2.cpp /Fe:sdk_loopback2.exe /link ole32.lib uuid.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")

static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x00000000: return "S_OK";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x88890009: return "INVALID_SIZE";
    case 0x8889000a: return "DEVICE_IN_USE";
    case 0x8889000e: return "EXCL_NOT_ALLOWED";
    case 0x8889000f: return "ENDPOINT_CREATE_FAILED";
    case 0x88890020: return "INVALID_DEVICE_PERIOD";
    case 0x88890021: return "INVALID_STREAM_FLAG";
    case 0x80004002: return "E_NOINTERFACE";
    case 0x80070057: return "E_INVALIDARG";
    default: break;
    }
    return "ERR";
}

static void copyW(wchar_t* dst, size_t cap, const wchar_t* src)
{
    if (!src) { dst[0] = 0; return; }
    size_t n = wcslen(src);
    if (n >= cap) n = cap - 1;
    memcpy(dst, src, n * sizeof(wchar_t));
    dst[n] = 0;
}

// A render client that writes a sine into the endpoint's own mix format.
struct Renderer {
    IAudioClient* client = nullptr;
    IAudioRenderClient* rc = nullptr;
    const WAVEFORMATEX* fmt = nullptr;
    uint32_t framePos = 0;

    bool open(IMMDevice* dev, const WAVEFORMATEX* mix)
    {
        fmt = mix;
        HRESULT hr = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&client);
        if (FAILED(hr)) { printf("    renderer Activate 0x%08X\n", (unsigned)hr); return false; }

        // Query the render interface BOTH before and after Initialize.  The
        // documented order is Initialize first, but if an endpoint only
        // publishes IAudioRenderClient during activation, an E_NOINTERFACE
        // afterwards would be our ordering bug rather than the endpoint's.
        IAudioRenderClient* early = nullptr;
        HRESULT hrEarly = client->QueryInterface(__uuidof(IAudioRenderClient), (void**)&early);
        printf("    QI IAudioRenderClient (before Initialize) 0x%08X %s\n",
               (unsigned)hrEarly, nameOf(hrEarly));
        if (early) early->Release();

        hr = client->Initialize(AUDCLNT_SHAREMODE_SHARED, 0, 0, 0, mix, NULL);
        if (FAILED(hr)) {
            printf("    renderer Initialize 0x%08X %s\n", (unsigned)hr, nameOf(hr));
            client->Release(); client = nullptr; return false;
        }
        hr = client->QueryInterface(__uuidof(IAudioRenderClient), (void**)&rc);
        printf("    QI IAudioRenderClient (after  Initialize) 0x%08X %s\n",
               (unsigned)hr, nameOf(hr));
        if (FAILED(hr)) { client->Release(); client = nullptr; return false; }
        if (FAILED(client->Start())) {
            printf("    renderer Start failed\n");
            rc->Release(); client->Release(); rc = nullptr; client = nullptr; return false;
        }
        return true;
    }

    // Writes up to 400 ms of sine.  Returns false only on a hard failure.
    bool pump(double rate)
    {
        UINT32 avail = 0;
        if (FAILED(client->GetBufferSize(&avail)) || avail == 0) return true;
        if (avail > (UINT32)(rate * 0.4)) avail = (UINT32)(rate * 0.4);

        BYTE* p = nullptr;
        HRESULT hr = rc->GetBuffer(avail, &p);
        if (hr == AUDCLNT_S_BUFFER_EMPTY || hr == AUDCLNT_E_OUT_OF_ORDER) return true;
        if (FAILED(hr) || !p) return false;

        const int ch = fmt->nChannels;
        const int bytesPerSample = (fmt->wBitsPerSample + 7) / 8;
        const bool isFloat = (fmt->wFormatTag == WAVE_FORMAT_IEEE_FLOAT);
        for (UINT32 f = 0; f < avail; ++f) {
            const double t = (double)(framePos + f) / rate;
            const float  v = (float)(0.25 * sin(2.0 * 3.14159265358979 * 440.0 * t));
            for (int c = 0; c < ch; ++c) {
                BYTE* s = p + ((size_t)f * ch + c) * bytesPerSample;
                if (isFloat) { memcpy(s, &v, 4); }
                else {
                    int32_t iv = (int32_t)(v * 2147483647.0);
                    if (bytesPerSample == 4)      memcpy(s, &iv, 4);
                    else if (bytesPerSample == 3) { s[0] = (BYTE)iv; s[1] = (BYTE)(iv >> 8); s[2] = (BYTE)(iv >> 16); }
                    else if (bytesPerSample == 2) { int16_t iv16 = (int16_t)(v * 32767.0f); memcpy(s, &iv16, 2); }
                }
            }
        }
        framePos += avail;
        hr = rc->ReleaseBuffer(avail, 0);
        return SUCCEEDED(hr);
    }

    void close()
    {
        if (client) client->Stop();
        if (rc) { rc->Release(); rc = nullptr; }
        if (client) { client->Release(); client = nullptr; }
    }
};

int main(int argc, char** argv)
{
    const char* filter = (argc > 1) ? argv[1] : NULL;
    const double seconds = (argc > 2) ? atof(argv[2]) : 2.0;

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) return 1;
    IMMDeviceEnumerator* en = NULL;
    if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                               __uuidof(IMMDeviceEnumerator), (void**)&en))) return 1;
    IMMDeviceCollection* coll = NULL;
    if (FAILED(en->EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE, &coll))) return 1;
    UINT n = 0; coll->GetCount(&n);

    printf("loopback capture with a live renderer on the same endpoint\n\n");

    int endpointsThatCaptured = 0;
    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;
        wchar_t wname[256] = L"";
        {
            LPWSTR pid = NULL;
            if (SUCCEEDED(dev->GetId(&pid)) && pid) {
                wchar_t* dot = wcschr(pid, L'.');
                wchar_t* br = dot ? wcschr(dot, L'{') : NULL;
                copyW(wname, sizeof wname / sizeof wname[0], br ? br : pid);
            }
            CoTaskMemFree(pid);
        }
        char ascii[300]; { size_t k = 0; for (k = 0; wname[k] && k + 1 < sizeof ascii; ++k) ascii[k] = (char)wname[k]; ascii[k] = 0; }
        if (filter && !strstr(ascii, filter)) { dev->Release(); continue; }

        printf("== [%u] %s\n", i, ascii);

        // mix format for both halves
        IAudioClient* tmp = NULL;
        WAVEFORMATEX* mix = NULL;
        if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&tmp)) || !tmp) {
            dev->Release(); continue;
        }
        tmp->GetMixFormat(&mix);
        tmp->Release();
        if (!mix) { dev->Release(); continue; }
        const double rate = (double)mix->nSamplesPerSec;
        printf("    mix %u Hz, %u ch, tag=0x%04X %u-bit\n",
               mix->nSamplesPerSec, mix->nChannels, mix->wFormatTag, mix->wBitsPerSample);

        Renderer rend;
        if (!rend.open(dev, mix)) { CoTaskMemFree(mix); dev->Release(); continue; }
        printf("    renderer started\n");

        // loopback capturer
        IAudioClient* cap = nullptr;
        IAudioCaptureClient* capi = nullptr;
        hr = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&cap);
        if (FAILED(hr) || !cap) { printf("    capture Activate 0x%08X\n", (unsigned)hr); rend.close(); CoTaskMemFree(mix); dev->Release(); continue; }
        hr = cap->Initialize(AUDCLNT_SHAREMODE_SHARED, AUDCLNT_STREAMFLAGS_LOOPBACK,
                             0, 0, mix, NULL);
        printf("    capture Initialize 0x%08X %s\n", (unsigned)hr, nameOf(hr));
        if (FAILED(hr)) { cap->Release(); rend.close(); CoTaskMemFree(mix); dev->Release(); continue; }

        hr = cap->QueryInterface(__uuidof(IAudioCaptureClient), (void**)&capi);
        printf("    capture QI 0x%08X %s\n", (unsigned)hr, nameOf(hr));
        if (SUCCEEDED(hr) && capi && SUCCEEDED(cap->Start())) {
            double peak = 0.0;
            ULONGLONG total = 0;
            const ULONGLONG want = (ULONGLONG)(rate * seconds);
            ULONGLONG deadline = GetTickCount64() + (ULONGLONG)(seconds * 1000) + 2000;
            while (total < want && GetTickCount64() < deadline) {
                if (!rend.pump(rate)) break;
                for (;;) {
                    UINT32 pk = 0;
                    if (FAILED(capi->GetNextPacketSize(&pk)) || pk == 0) break;
                    BYTE* p = nullptr; UINT32 avail = 0; DWORD flags = 0;
                    if (FAILED(capi->GetBuffer(&p, &avail, &flags, nullptr, nullptr)) || !p) break;
                    const int ch = mix->nChannels;
                    const int bps = (mix->wBitsPerSample + 7) / 8;
                    const bool isF = (mix->wFormatTag == WAVE_FORMAT_IEEE_FLOAT);
                    for (UINT32 f = 0; f < avail; ++f) {
                        for (int c = 0; c < ch; ++c) {
                            BYTE* s = p + ((size_t)f * ch + c) * bps;
                            float v = 0;
                            if (isF) memcpy(&v, s, 4);
                            else if (bps == 4) { int32_t iv; memcpy(&iv, s, 4); v = (float)(iv / 2147483648.0); }
                            else if (bps == 3) { int32_t iv = (int32_t)((uint32_t)s[0] | ((uint32_t)s[1] << 8) | ((uint32_t)s[2] << 16)); if (iv & 0x800000) iv |= ~0xFFFFFF; v = (float)(iv / 2147483648.0); }
                            else if (bps == 2) { int16_t iv; memcpy(&iv, s, 2); v = (float)(iv / 32768.0); }
                            const double a = v < 0 ? -(double)v : (double)v;
                            if (a > peak) peak = a;
                        }
                    }
                    total += avail;
                    capi->ReleaseBuffer(avail);
                }
                Sleep(5);
            }
            printf("    captured %llu frames, peak |sample| = %.6f  %s\n",
                   total, peak, peak > 0.001 ? "<-- REAL AUDIO CAPTURED" : "(silence)");
            if (peak > 0.001) ++endpointsThatCaptured;
            cap->Stop();
        }
        if (capi) capi->Release();
        cap->Release();
        rend.close();
        CoTaskMemFree(mix);
        dev->Release();
        printf("\n");
    }
    printf("== endpoints that actually captured the renderer: %d ==\n", endpointsThatCaptured);
    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}