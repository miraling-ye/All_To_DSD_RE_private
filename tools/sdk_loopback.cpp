// sdk_loopback.cpp -- does WASAPI loopback capture work on this machine, at all?
//
// Built against the real Windows SDK, sharing no code with the MinGW program.
// The MinGW build reports E_NOINTERFACE for IAudioCaptureClient after a
// loopback Initialize; this settles whether that is our bug or the machine.
//
// Build: cl /nologo /EHsc sdk_loopback.cpp /Fe:sdk_loopback.exe /link ole32.lib uuid.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")

static const PROPERTYKEY kPKEY_FriendlyName =
    { { 0xa45c254e, 0xdf1c, 0x4efd, { 0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0 } }, 14 };

static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x00000000: return "S_OK";
    case 0x80004002: return "E_NOINTERFACE";
    case 0x80070057: return "E_INVALIDARG";
    case 0x80004003: return "E_POINTER";
    case 0x80070005: return "E_ACCESSDENIED";
    case 0x88890008: return "AUDCLNT_E_UNSUPPORTED_FORMAT";
    case 0x8889000f: return "AUDCLNT_E_ENDPOINT_CREATE_FAILED";
    default: break;
    }
    if (((unsigned)h & 0xFFFFF000u) == 0x88890000u) return "AUDCLNT_E_";
    return SUCCEEDED(h) ? "S_OK-ish" : "failure";
}

static void copyW(wchar_t* d, size_t cap, const wchar_t* s)
{
    if (!s) { d[0] = 0; return; }
    size_t n = wcslen(s); if (n >= cap) n = cap - 1;
    memcpy(d, s, n * sizeof(wchar_t)); d[n] = 0;
}

int main()
{
    CoInitializeEx(NULL, COINIT_MULTITHREADED);
    IMMDeviceEnumerator* en = NULL;
    if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                                __uuidof(IMMDeviceEnumerator), (void**)&en))) {
        printf("enumerator failed\n"); return 1;
    }
    IMMDeviceCollection* coll = NULL;
    en->EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE, &coll);
    UINT n = 0; coll->GetCount(&n);

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;

        wchar_t nm[256] = L"";
        IPropertyStore* ps = NULL;
        if (SUCCEEDED(dev->OpenPropertyStore(STGM_READ, &ps)) && ps) {
            PROPVARIANT pv; PropVariantInit(&pv);
            if (SUCCEEDED(ps->GetValue(kPKEY_FriendlyName, &pv)) && pv.vt == VT_LPWSTR && pv.pwszVal)
                copyW(nm, 256, pv.pwszVal);
            PropVariantClear(&pv); ps->Release();
        }
        LPWSTR pid = NULL; dev->GetId(&pid);
        wchar_t id[192] = L""; if (pid) copyW(id, 192, pid);
        CoTaskMemFree(pid);

        IAudioClient* c = NULL;
        if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c) {
            printf("[%u] %-34s Activate failed\n", i, nm); dev->Release(); continue;
        }

        WAVEFORMATEX* mix = NULL;
        HRESULT hm = c->GetMixFormat(&mix);

        // Ask for float32 at the mix rate, exactly as a loopback stream must.
        WAVEFORMATEXTENSIBLE fx; ZeroMemory(&fx, sizeof fx);
        fx.Format.wFormatTag      = WAVE_FORMAT_EXTENSIBLE;
        fx.Format.nChannels       = mix ? mix->nChannels : 2;
        fx.Format.nSamplesPerSec  = mix ? mix->nSamplesPerSec : 48000;
        fx.Format.wBitsPerSample  = 32;
        fx.Format.nBlockAlign     = fx.Format.nChannels * 4;
        fx.Format.nAvgBytesPerSec = fx.Format.nSamplesPerSec * fx.Format.nBlockAlign;
        fx.Format.cbSize          = 22;
        fx.Samples.wValidBitsPerSample = 32;
        fx.dwChannelMask          = 3;
        fx.SubFormat              = KSDATAFORMAT_SUBTYPE_IEEE_FLOAT;

        printf("\n[%u] %-34s\n", i, nm);
        printf("    %ls\n", id);
        printf("    mix          : 0x%08X %s", (unsigned)hm, nameOf(hm));
        if (SUCCEEDED(hm) && mix)
            printf("  tag=0x%04X %u ch %u Hz %u-bit", mix->wFormatTag,
                   mix->nChannels, mix->nSamplesPerSec, mix->wBitsPerSample);
        printf("\n");

        HRESULT hi = c->Initialize(AUDCLNT_SHAREMODE_SHARED,
                                   AUDCLNT_STREAMFLAGS_LOOPBACK, 0, 0,
                                   (const WAVEFORMATEX*)&fx, NULL);
        printf("    Initialize   : 0x%08X %s\n", (unsigned)hi, nameOf(hi));

        if (SUCCEEDED(hi)) {
            IAudioCaptureClient* cap = NULL;
            HRESULT hq = c->QueryInterface(__uuidof(IAudioCaptureClient), (void**)&cap);
            printf("    QI Capture   : 0x%08X %s\n", (unsigned)hq, nameOf(hq));
            if (SUCCEEDED(hq) && cap) {
                UINT32 bs = 0; c->GetBufferSize(&bs);
                printf("    capture buf  : %u frames\n", bs);
                c->Start();
                Sleep(400);
                UINT32 av = 0;
                HRESULT hg = cap->GetNextPacketSize(&av);
                printf("    GetNextPacket: 0x%08X %s  avail=%u\n",
                       (unsigned)hg, nameOf(hg), av);
                if (SUCCEEDED(hg) && av) {
                    BYTE* p = NULL; UINT32 got = 0; DWORD fl = 0;
                    HRESULT hb = cap->GetBuffer(&p, &got, &fl, NULL, NULL);
                    printf("    GetBuffer    : 0x%08X %s  frames=%u flags=0x%lX\n",
                           (unsigned)hb, nameOf(hb), got, (unsigned long)fl);
                    if (SUCCEEDED(hb) && p && got) {
                        float f; memcpy(&f, p, 4);
                        printf("    first sample : %.9g\n", (double)f);
                    }
                    if (SUCCEEDED(hb)) cap->ReleaseBuffer(got);
                }
                c->Stop();
                cap->Release();
            }
        }
        if (mix) CoTaskMemFree(mix);
        c->Release(); dev->Release();
    }
    coll->Release(); en->Release(); CoUninitialize();
    return 0;
}