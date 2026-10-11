// sdk_raw.cpp -- the last avenue: does a RAW client property change what the
// driver will accept at DSD rates?
//
// flac2dsf.cpp's DsdDeviceOut calls IAudioClient2::SetClientProperties with
// AUDCLNT_STREAMOPTIONS_RAW | _MATCH_FORMAT before Initialize, but every probe
// so far (sdk_excl, sdk_init, sdk_matrix, sdk_highrate) called Initialize with
// no client properties set at all.  If a driver gates its DSD formats behind
// RAW, those probes would have reported the ceiling one notch lower than the
// truth.  So: same DSD rates, same shapes, RAW / MATCH_FORMAT / neither, and
// print which combination if any opens.
//
// Build: cl /nologo /EHsc /W3 sdk_raw.cpp /Fe:sdk_raw.exe /link ole32.lib uuid.lib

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
    case 0x00000000: return "OK";
    case 0x88890006: return "BUFFER_TOO_LARGE";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x88890009: return "INVALID_SIZE";
    case 0x88890019: return "BUFSIZE_NOT_ALIGNED";
    case 0x88890020: return "INVALID_DEVICE_PERIOD";
    case 0x88890021: return "INVALID_STREAM_FLAG";
    case 0x88890027: return "RAW_MODE_UNSUPPORTED";
    case 0x88890028: return "ENGINE_PERIODICITY_LOCKED";
    case 0x88890029: return "ENGINE_FORMAT_LOCKED";
    case 0x80070057: return "E_INVALIDARG";
    case 0x80004003: return "E_POINTER";
    default: break;
    }
    return "ERR";
}

static const GUID kIid2 =
    { 0x294935CE, 0x8176, 0x4A9C,{ 0x93, 0xE1, 0x19, 0xF4, 0x00, 0x50, 0x2E, 0xB0 } }; // IAudioClient2

struct Shape { const char* label; WORD bits, align; };

static void buildFormat(WAVEFORMATEXTENSIBLE& x, const Shape& s, DWORD rate)
{
    ZeroMemory(&x, sizeof x);
    WAVEFORMATEX& f = x.Format;
    f.wFormatTag          = WAVE_FORMAT_EXTENSIBLE;
    f.nChannels           = 2;
    f.nSamplesPerSec      = rate;
    f.wBitsPerSample      = s.bits;
    f.nBlockAlign         = s.align;
    f.nAvgBytesPerSec     = (DWORD)((UINT64)rate * s.align);
    f.cbSize              = 22;
    x.Samples.wValidBitsPerSample = s.bits;
    x.dwChannelMask       = 0x3;
    x.SubFormat           = KSDATAFORMAT_SUBTYPE_PCM;
}

static REFERENCE_TIME snapFrames(REFERENCE_TIME t, DWORD rate)
{
    if (rate == 0 || t <= 0) return t;
    double f = (double)t * (double)rate / 1e7;
    if (f < 1.0) return 0;
    REFERENCE_TIME r = (REFERENCE_TIME)((double)(long long)f * 1e7 / (double)rate + 0.5);
    return r > 0 ? r : 1;
}

// opts == 0xffffffff means "do not call SetClientProperties at all".
static HRESULT attempt(IMMDevice* dev, const WAVEFORMATEX* fmt,
                       REFERENCE_TIME per, REFERENCE_TIME buf, DWORD opts)
{
    IAudioClient* c = NULL;
    if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c)
        return E_FAIL;
    if (opts != 0xffffffffu) {
        IAudioClient2* c2 = NULL;
        if (SUCCEEDED(c->QueryInterface(kIid2, (void**)&c2)) && c2) {
            AudioClientProperties p;
            ZeroMemory(&p, sizeof p);
            p.cbSize    = sizeof p;
            p.bIsOffload = FALSE;
            p.eCategory = AudioCategory_Other;
            p.Options   = (AUDCLNT_STREAMOPTIONS)opts;
            HRESULT hp = c2->SetClientProperties(&p);
            c2->Release();
            if (FAILED(hp)) { c->Release(); return hp; }
        }
    }
    HRESULT hr = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, buf, per, fmt, NULL);
    if (SUCCEEDED(hr)) {
        UINT32 bs = 0;
        if (FAILED(c->GetBufferSize(&bs))) hr = E_FAIL;
    }
    c->Release();
    return hr;
}

int main(int argc, char** argv)
{
    const char* filter = (argc > 1) ? argv[1] : NULL;

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) return 1;
    IMMDeviceEnumerator* en = NULL;
    if (FAILED(CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                               __uuidof(IMMDeviceEnumerator), (void**)&en))) return 1;
    IMMDeviceCollection* coll = NULL;
    if (FAILED(en->EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE, &coll))) return 1;
    UINT n = 0; coll->GetCount(&n);

    static const DWORD kRates[] = { 2822400, 5644800, 11289600 };
    static const char* kRateNm[] = { "2.822M (DSD64)", "5.645M (DSD128)", "11.29M (DSD256)" };
    static const Shape kShapes[] = {
        { "extpcm1",  1, 2 },
        { "extpcm8",  8, 2 },
        { "extpcm24", 24, 6 },
        { "extpcm32", 32, 8 },
    };
    // AUDCLNT_STREAMOPTIONS_RAW=0x1, _MATCH_FORMAT=0x2
    struct Opts { const char* label; DWORD v; };
    static const Opts kOpts[] = {
        { "no SetClientProperties", 0xffffffffu },
        { "RAW(0x1)",               0x1u },
        { "MATCH_FORMAT(0x2)",      0x2u },
        { "RAW|MATCH(0x3)",         0x3u },
    };

    printf("DSD-rate probe WITH and WITHOUT IAudioClient2 client properties\n");
    printf("if RAW changes anything, the earlier 384 kHz ceiling was one notch low.\n\n");

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;
        char id[192] = { 0 };
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) {
            size_t k = 0;
            for (k = 0; pid[k] && k + 1 < 192; ++k) id[k] = (char)pid[k];
            id[k] = 0;
        }
        CoTaskMemFree(pid);
        if (filter && !strstr(id, filter)) { dev->Release(); continue; }

        REFERENCE_TIME defPer = 0, minPer = 0;
        {
            IAudioClient* c = NULL;
            if (SUCCEEDED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) && c) {
                c->GetDevicePeriod(&defPer, &minPer);
                c->Release();
            }
        }
        printf("== [%u] %s   defPer=%lldus\n", i, id, (long long)defPer / 10000);

        int anyOK = 0;
        for (size_t r = 0; r < 3; ++r) {
            for (size_t s = 0; s < sizeof kShapes / sizeof kShapes[0]; ++s) {
                WAVEFORMATEXTENSIBLE x;
                buildFormat(x, kShapes[s], kRates[r]);
                REFERENCE_TIME per = snapFrames(defPer, kRates[r]);
                if (per <= 0) per = defPer;
                for (size_t o = 0; o < sizeof kOpts / sizeof kOpts[0]; ++o) {
                    REFERENCE_TIME buf = per * 2;
                    HRESULT e = attempt(dev, (const WAVEFORMATEX*)&x, per, buf, kOpts[o].v);
                    if (SUCCEEDED(e)) {
                        printf("   OK  %-16s %-10s %-22s per=%lldus\n",
                               kRateNm[r], kShapes[s].label, kOpts[o].label,
                               (long long)per / 10000);
                        ++anyOK;
                    } else if (e != AUDCLNT_E_UNSUPPORTED_FORMAT &&
                               e != AUDCLNT_E_INVALID_DEVICE_PERIOD &&
                               e != AUDCLNT_E_RAW_MODE_UNSUPPORTED &&
                               e != (HRESULT)0x80070057u) {
                        printf("   ..  %-16s %-10s %-22s %s (0x%08X)\n",
                               kRateNm[r], kShapes[s].label, kOpts[o].label,
                               nameOf(e), (unsigned)e);
                    }
                }
            }
        }
        if (!anyOK)
            printf("   -> no DSD rate opened under any client-property setting\n");
        printf("\n");
        dev->Release();
    }
    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}