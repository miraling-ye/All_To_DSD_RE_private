// sdk_qi.cpp -- what does IMMDevice::Activate actually hand back?
//
// Both earlier probes hit E_NOINTERFACE: IAudioRenderClient on every render
// endpoint, IAudioCaptureClient on every loopback render endpoint.  That is
// either a dead audio stack or something narrower, and the way to tell them
// apart is a differential: a CAPTURE endpoint's IAudioClient should implement
// IAudioCaptureClient.  If the microphone endpoint hands it over, the engine is
// alive and the fault is specific to render endpoints.  If it does not, the
// whole WASAPI data path is unavailable on this host.
//
// Each interface is queried both before and after Initialize, because "only
// published during activation" would otherwise look identical to "never".
//
// Build: cl /nologo /EHsc /W3 sdk_qi.cpp /Fe:sdk_qi.exe /link ole32.lib uuid.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>
#include <string.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")

static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x00000000: return "S_OK";
    case 0x80004002: return "E_NOINTERFACE";
    case 0x80004003: return "E_POINTER";
    case 0x80070005: return "E_ACCESSDENIED";
    case 0x80070057: return "E_INVALIDARG";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x8889000a: return "DEVICE_IN_USE";
    case 0x8889000e: return "EXCL_NOT_ALLOWED";
    case 0x88890020: return "INVALID_DEVICE_PERIOD";
    case 0x88890021: return "INVALID_STREAM_FLAG";
    case 0x88890022: return "ENDPOINT_OFFLOAD_NOT_CAPABLE";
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

static void report(const char* what, HRESULT h)
{
    printf("        %-34s 0x%08X %s\n", what, (unsigned)h, nameOf(h));
}

// A driver that refuses shared-mode streaming hands back a shared client with
// no data interface at all, so E_NOINTERFACE after a SHARED Initialize says
// nothing about whether EXCLUSIVE works.  This builds the plainest exclusive
// format there is -- 48 kHz, 2ch, 16-bit integer WAVEFORMATEX, the same one
// sdk_init.cpp proved Initialize accepts on every endpoint here.
static void exclusiveProbe(IMMDevice* dev)
{
    WAVEFORMATEX wf;
    ZeroMemory(&wf, sizeof wf);
    wf.wFormatTag      = WAVE_FORMAT_PCM;
    wf.nChannels       = 2;
    wf.nSamplesPerSec  = 48000;
    wf.wBitsPerSample  = 16;
    wf.nBlockAlign     = 4;
    wf.nAvgBytesPerSec = 48000 * 4;

    IAudioClient* c = NULL;
    HRESULT ha = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c);
    report("EXCL Activate", ha);
    if (FAILED(ha) || !c) return;

    REFERENCE_TIME per = 10000, minPer = 0;
    c->GetDevicePeriod(&per, &minPer);
    HRESULT hi = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, per * 3, per, &wf, NULL);
    report("EXCL Initialize(48k/2/16 pcm)", hi);
    if (SUCCEEDED(hi)) {
        UINT32 bs = 0;
        report("EXCL GetBufferSize", c->GetBufferSize(&bs));
        printf("        EXCL buffer frames                 %u\n", (unsigned)bs);
    }
    IAudioRenderClient* rc = nullptr;
    IAudioCaptureClient* cc = nullptr;
    report("EXCL QI IAudioRenderClient", c->QueryInterface(__uuidof(IAudioRenderClient), (void**)&rc));
    report("EXCL QI IAudioCaptureClient", c->QueryInterface(__uuidof(IAudioCaptureClient), (void**)&cc));
    // Last sequencing hypothesis: maybe the data interface only appears once the
    // stream is actually running.  The documented order is QI-then-Start, but
    // "works only after Start" and "never works" look identical without this.
    if (!rc) {
        report("EXCL Start", c->Start());
        report("EXCL QI IAudioRenderClient (after Start)",
               c->QueryInterface(__uuidof(IAudioRenderClient), (void**)&rc));
    }
    if (rc) {
        UINT32 frames = 0; BYTE* buf = nullptr;
        HRESULT hg = rc->GetBuffer(frames, &buf);
        report("EXCL render GetBuffer", hg);
        if (SUCCEEDED(hg) && frames) rc->ReleaseBuffer(frames, 0);
    }
    if (rc) rc->Release();
    if (cc) cc->Release();
    c->Release();
}

static void sweep(EDataFlow flow, const char* flowName)
{
    IMMDeviceEnumerator* en = NULL;
    if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                               __uuidof(IMMDeviceEnumerator), (void**)&en))) return;
    IMMDeviceCollection* coll = NULL;
    if (FAILED(en->EnumAudioEndpoints(flow, DEVICE_STATE_ACTIVE, &coll))) { en->Release(); return; }
    UINT n = 0; coll->GetCount(&n);
    printf("\n=== %u active %s endpoints ===\n", n, flowName);

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;
        wchar_t wname[256] = L"";
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) {
            wchar_t* dot = wcschr(pid, L'.');
            wchar_t* br = dot ? wcschr(dot, L'{') : NULL;
            copyW(wname, sizeof wname / sizeof wname[0], br ? br : pid);
        }
        CoTaskMemFree(pid);
        char ascii[300]; { size_t k = 0; for (k = 0; wname[k] && k + 1 < sizeof ascii; ++k) ascii[k] = (char)wname[k]; ascii[k] = 0; }

        DWORD st = 0; dev->GetState(&st);
        printf("  [%u] %s   state=0x%lX\n", i, ascii, (unsigned long)st);

        IAudioClient* c = NULL;
        HRESULT ha = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c);
        report("Activate(IAudioClient)", ha);
        if (FAILED(ha) || !c) { dev->Release(); continue; }

        IAudioRenderClient* rc = nullptr;
        IAudioCaptureClient* cc = nullptr;
        report("QI IAudioRenderClient (pre-init)",
               c->QueryInterface(__uuidof(IAudioRenderClient), (void**)&rc));
        report("QI IAudioCaptureClient (pre-init)",
               c->QueryInterface(__uuidof(IAudioCaptureClient), (void**)&cc));

        WAVEFORMATEX* mix = nullptr;
        HRESULT hm = c->GetMixFormat(&mix);
        report("GetMixFormat", hm);
        if (SUCCEEDED(hm) && mix) {
            // A loopback flag is only meaningful on a render endpoint; asking a
            // capture endpoint for it would fail for an uninteresting reason.
            DWORD flags = (flow == eRender) ? AUDCLNT_STREAMFLAGS_LOOPBACK : 0;
            HRESULT hi = c->Initialize(AUDCLNT_SHAREMODE_SHARED, flags, 0, 0, mix, NULL);
            printf("        Initialize(flags=0x%08X)        0x%08X %s\n",
                   flags, (unsigned)hi, nameOf(hi));
            UINT32 bs = 0;
            report("GetBufferSize", c->GetBufferSize(&bs));
            printf("        buffer frames                   %u\n", (unsigned)bs);
            report("QI IAudioRenderClient (post-init)",
                   c->QueryInterface(__uuidof(IAudioRenderClient), (void**)&rc));
            report("QI IAudioCaptureClient (post-init)",
                   c->QueryInterface(__uuidof(IAudioCaptureClient), (void**)&cc));
            report("Start", c->Start());
            CoTaskMemFree(mix);
        }
        if (rc) rc->Release();
        if (cc) cc->Release();
        c->Release();
        exclusiveProbe(dev);
        dev->Release();
    }
    coll->Release();
    en->Release();
}

int main(void)
{
    printf("IMMDevice::Activate -> IAudioClient : which data-path interfaces exist?\n");

    // Print the interface GUIDs we are actually passing.  If these disagree with
    // the published values, every E_NOINTERFACE below is our bug, not the
    // endpoint's -- and no amount of driver archaeology would find it.
    {
        GUID g;
        g = __uuidof(IAudioClient);
        printf("__uuidof(IAudioClient)       %08lX-%04X-%04X-%02X%02X-%02X%02X%02X%02X%02X%02X  (want 1CB9AD4C-DBFA-4C32-B178-C2F568A703B2)\n",
               g.Data1, g.Data2, g.Data3, g.Data4[0], g.Data4[1], g.Data4[2],
               g.Data4[3], g.Data4[4], g.Data4[5], g.Data4[6], g.Data4[7]);
        g = __uuidof(IAudioRenderClient);
        printf("__uuidof(IAudioRenderClient) %08lX-%04X-%04X-%02X%02X-%02X%02X%02X%02X%02X%02X  (want F294ACFC-3146-4483-A7BF-ADDCA7C260E2)\n",
               g.Data1, g.Data2, g.Data3, g.Data4[0], g.Data4[1], g.Data4[2],
               g.Data4[3], g.Data4[4], g.Data4[5], g.Data4[6], g.Data4[7]);
        g = __uuidof(IAudioCaptureClient);
        printf("__uuidof(IAudioCaptureClient) %08lX-%04X-%04X-%02X%02X-%02X%02X%02X%02X%02X%02X  (want C8ADBD64-E71E-48A0-A4DE-185C395CD317)\n",
               g.Data1, g.Data2, g.Data3, g.Data4[0], g.Data4[1], g.Data4[2],
               g.Data4[3], g.Data4[4], g.Data4[5], g.Data4[6], g.Data4[7]);
    }

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { printf("CoInitializeEx failed\n"); return 1; }

    // Which endpoint is the system actually using?  If that one is not in the
    // ACTIVE list below, we have been probing the wrong objects entirely.
    {
        IMMDeviceEnumerator* e0 = NULL;
        if (SUCCEEDED(CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                                      __uuidof(IMMDeviceEnumerator), (void**)&e0)) && e0) {
            const EDataFlow flows[2] = { eRender, eCapture };
            const char* nm[2] = { "DEFAULT RENDER", "DEFAULT CAPTURE" };
            for (int k = 0; k < 2; ++k) {
                IMMDevice* d = NULL;
                HRESULT hd = e0->GetDefaultAudioEndpoint(flows[k], eConsole, &d);
                printf("%s GetDefaultAudioEndpoint 0x%08X %s", nm[k], (unsigned)hd, nameOf(hd));
                if (SUCCEEDED(hd) && d) {
                    LPWSTR pid = NULL;
                    if (SUCCEEDED(d->GetId(&pid)) && pid) printf("  %ls", pid);
                    CoTaskMemFree(pid);
                    exclusiveProbe(d);
                    d->Release();
                }
                printf("\n");
            }
            e0->Release();
        }
    }

    sweep(eRender,  "RENDER");
    sweep(eCapture, "CAPTURE");
    CoUninitialize();
    return 0;
}