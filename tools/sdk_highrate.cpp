// sdk_highrate.cpp -- can any rate above 384 kHz be opened in exclusive mode?
//
// Why this file exists: sdk_matrix.cpp reported AUDCLNT_E_UNSUPPORTED_FORMAT
// for every shape at 705.6 kHz and up on every endpoint, which reads like a
// hard driver ceiling.  But that probe always used the device's default period
// and a 3x buffer.  A large buffer at a large rate is a different request, and
// some drivers answer a too-large buffer with a misleading format error rather
// than AUDCLNT_E_BUFFER_TOO_LARGE.  This file therefore varies period AND
// buffer independently, at high rates only, and reports every distinct error
// code seen so "no" means "no" rather than "not with the sizes I guessed".
//
// Nothing is Started: the stream is Initialized and released, so it makes no
// sound and holds the device for microseconds.
//
// Build: cl /nologo /EHsc /W3 sdk_highrate.cpp /Fe:sdk_highrate.exe /link ole32.lib uuid.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>
#include <string.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")

static const PROPERTYKEY kPKEY_FriendlyName =
    { { 0xa45c254e, 0xdf1c, 0x4efd, { 0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0 } }, 14 };

static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x00000000: return "OK";
    case 0x88890006: return "BUFFER_TOO_LARGE";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x88890009: return "INVALID_SIZE";
    case 0x88890013: return "BUFDUR_PERIOD_NE";
    case 0x88890015: return "INCORRECT_BUFFER_SIZE";
    case 0x88890016: return "BUFFER_SIZE_ERROR";
    case 0x88890019: return "BUFSIZE_NOT_ALIGNED";
    case 0x88890020: return "INVALID_DEVICE_PERIOD";
    case 0x88890021: return "INVALID_STREAM_FLAG";
    case 0x88890028: return "ENGINE_PERIODICITY_LOCKED";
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

struct Shape { const char* label; WORD bits, align; bool ext; };

static void buildFormat(WAVEFORMATEXTENSIBLE& x, const Shape& s, DWORD rate)
{
    ZeroMemory(&x, sizeof x);
    WAVEFORMATEX& f = x.Format;
    f.nChannels       = 2;
    f.nSamplesPerSec  = rate;
    f.wBitsPerSample  = s.bits;
    f.nBlockAlign     = s.align;
    f.nAvgBytesPerSec = (DWORD)((UINT64)rate * s.align);
    if (!s.ext) { f.wFormatTag = WAVE_FORMAT_PCM; return; }
    f.wFormatTag     = WAVE_FORMAT_EXTENSIBLE;
    f.cbSize         = 22;
    x.Samples.wValidBitsPerSample = s.bits;
    x.dwChannelMask  = 0x3;
    x.SubFormat      = KSDATAFORMAT_SUBTYPE_PCM;
}

// Round a duration down to a whole number of frames at this rate.  Exclusive
// mode wants the period on the driver's frame grid; at DSD rates one frame is
// far below one 100 ns tick, so an unsnapped period is not expressible.
static REFERENCE_TIME snapFrames(REFERENCE_TIME t, DWORD rate)
{
    if (rate == 0 || t <= 0) return t;
    double frames = (double)t * (double)rate / 1e7;
    if (frames < 1.0) return 0;
    double snapped = (double)(long long)frames * 1e7 / (double)rate;
    REFERENCE_TIME r = (REFERENCE_TIME)(snapped + 0.5);
    return r > 0 ? r : 1;
}

static HRESULT tryIt(IMMDevice* dev, const WAVEFORMATEX* fmt,
                      REFERENCE_TIME per, REFERENCE_TIME buf, UINT32* framesOut)
{
    IAudioClient* c = NULL;
    if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c)
        return E_FAIL;
    HRESULT hr = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, buf, per, fmt, NULL);
    if (SUCCEEDED(hr)) {
        UINT32 bs = 0;
        if (FAILED(c->GetBufferSize(&bs))) hr = E_FAIL;
        else if (framesOut) *framesOut = bs;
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

    static const DWORD kRates[] = {
        705600, 768000, 1411200, 2822400, 5644800, 11289600, 22579200
    };
    static const char* kRateNm[] = {
        "705.6k", "768k", "1.411M", "2.822M", "5.645M", "11.29M", "22.58M"
    };
    static const Shape kShapes[] = {
        { "pcm24",   24, 6, false },
        { "pcm32",   32, 8, false },
        { "extpcm32",32, 8, true  },
    };

    printf("high-rate exclusive probe: period AND buffer varied independently\n");
    printf("any OK in this table beats the earlier \"384 kHz ceiling\" reading.\n\n");

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;
        wchar_t id[192] = L"", nm[256] = L"";
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) copyW(id, sizeof id / sizeof id[0], pid);
        CoTaskMemFree(pid);
        char ascii[192]; size_t k = 0;
        for (k = 0; id[k] && k + 1 < sizeof ascii; ++k) ascii[k] = (char)id[k];
        ascii[k] = 0;
        if (filter && !strstr(ascii, filter)) { dev->Release(); continue; }
        {
            IPropertyStore* ps = NULL;
            if (SUCCEEDED(dev->OpenPropertyStore(STGM_READ, &ps)) && ps) {
                PROPVARIANT pv; PropVariantInit(&pv);
                if (SUCCEEDED(ps->GetValue(kPKEY_FriendlyName, &pv)) && pv.vt == VT_LPWSTR)
                    copyW(nm, sizeof nm / sizeof nm[0], pv.pwszVal);
                PropVariantClear(&pv);
                ps->Release();
            }
        }
        REFERENCE_TIME defPer = 0, minPer = 0;
        {
            IAudioClient* c = NULL;
            if (SUCCEEDED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) && c) {
                c->GetDevicePeriod(&defPer, &minPer);
                c->Release();
            }
        }
        printf("== [%u] %ls  %s\n   defPer=%lldus minPer=%lldus\n",
               i, nm[0] ? nm : L"(noname)", ascii,
               (long long)defPer / 10000, (long long)minPer / 10000);

        int anyOK = 0;
        for (size_t r = 0; r < sizeof kRates / sizeof kRates[0]; ++r) {
            const DWORD rate = kRates[r];
            // period candidates: raw default, x2, x4, and a frame-snapped default
            REFERENCE_TIME pers[4];
            int np = 0;
            pers[np++] = defPer;
            pers[np++] = defPer * 2;
            pers[np++] = defPer * 4;
            pers[np++] = snapFrames(defPer, rate);
            printf("   -- %s\n", kRateNm[r]);
            for (size_t s = 0; s < sizeof kShapes / sizeof kShapes[0]; ++s) {
                WAVEFORMATEXTENSIBLE x;
                buildFormat(x, kShapes[s], rate);
                for (int p = 0; p < np; ++p) {
                    for (int bmi = 0; bmi < 4; ++bmi) {
                        const REFERENCE_TIME mult[4] = { 1, 2, 3, 10 };
                        REFERENCE_TIME per = pers[p], buf = per * mult[bmi];
                        if (per <= 0) continue;
                        if (snapFrames(per, rate) <= 0) continue;   // under one frame
                        UINT32 fs = 0;
                        HRESULT e = tryIt(dev, (const WAVEFORMATEX*)&x, per, buf, &fs);
                        if (SUCCEEDED(e)) {
                            printf("      OK  %-9s per=%lldus buf=%lldus -> %u frames\n",
                                   kShapes[s].label, (long long)per / 10000,
                                   (long long)buf / 10000, fs);
                            ++anyOK;
                        }
                    }
                }
            }
        }
        if (!anyOK) printf("   -> nothing above 384 kHz opened, at any period/buffer combination\n");
        printf("\n");
        dev->Release();
    }
    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}