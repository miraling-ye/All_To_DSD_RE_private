// sdk_matrix.cpp -- ground-truth exclusive-mode capability matrix.
//
// Method note, learned the hard way on this machine: IAudioClient::
// IsFormatSupported(AUDCLNT_SHAREMODE_EXCLUSIVE, f) answers
// AUDCLNT_E_UNSUPPORTED_FORMAT for formats that Initialize then accepts with
// S_OK.  On this host it reported 0/36 while Initialize succeeded 6/6.  So
// this tool does not call IsFormatSupported at all.  Every cell below is the
// HRESULT of a real Initialize on a freshly activated client, which is the
// only answer that has ever been trustworthy here.
//
// A fresh IMMDevice/IAudioClient pair per cell: Initialize may only be called
// once per client, and a rejected Initialize leaves the client unusable.
// Nothing is Started, so no cell can be heard and no cell can steal focus.
//
// Usage:
//   sdk_matrix.exe                 sweep every active render endpoint
//   sdk_matrix.exe <guid-substr>   only endpoints whose id contains the text
//   sdk_matrix.exe capture         sweep capture endpoints instead
//
// Build: cl /nologo /EHsc /W3 sdk_matrix.cpp /Fe:sdk_matrix.exe /link ole32.lib uuid.lib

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
    case 0x88890004: return "DEV_INVALIDATED";
    case 0x88890005: return "NOT_STOPPED";
    case 0x88890006: return "BUFFER_TOO_LARGE";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x88890009: return "INVALID_SIZE";
    case 0x8889000a: return "DEVICE_IN_USE";
    case 0x8889000e: return "EXCL_NOT_ALLOWED";
    case 0x8889000f: return "ENDPOINT_CREATE_FAILED";
    case 0x88890012: return "EXCL_ONLY";
    case 0x88890015: return "INCORRECT_BUFFER_SIZE";
    case 0x88890016: return "BUFFER_SIZE_ERROR";
    case 0x88890019: return "BUFFER_SIZE_NOT_ALIGNED";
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

static void copyW(wchar_t* dst, size_t cap, const wchar_t* src)
{
    if (!src) { dst[0] = 0; return; }
    size_t n = wcslen(src);
    if (n >= cap) n = cap - 1;
    memcpy(dst, src, n * sizeof(wchar_t));
    dst[n] = 0;
}

struct Shape {
    const char* label;
    WORD ch;
    WORD bits;
    WORD align;      // bytes per frame, stated explicitly
    bool  ext;       // WAVEFORMATEXTENSIBLE
    bool  ieeeFloat; // EXTENSIBLE + IEEE_FLOAT subformat, else PCM
};

struct RateEnt { DWORD hz; const char* nm; };

static void buildFormat(WAVEFORMATEXTENSIBLE& x, const Shape& s, DWORD rate, bool asExt)
{
    ZeroMemory(&x, sizeof x);
    WAVEFORMATEX& f = x.Format;
    f.nChannels       = s.ch;
    f.nSamplesPerSec  = rate;
    f.wBitsPerSample  = s.bits;
    f.nBlockAlign     = s.align;
    f.nAvgBytesPerSec = (DWORD)((UINT64)rate * (s.align ? s.align : 1));
    if (!asExt) {
        f.wFormatTag = WAVE_FORMAT_PCM;
        return;
    }
    f.wFormatTag     = WAVE_FORMAT_EXTENSIBLE;
    f.cbSize         = 22;
    x.Samples.wValidBitsPerSample = s.bits;
    x.dwChannelMask  = (s.ch == 1) ? 0x4 : 0x3;
    x.SubFormat      = s.ieeeFloat ? KSDATAFORMAT_SUBTYPE_IEEE_FLOAT : KSDATAFORMAT_SUBTYPE_PCM;
}

// One Initialize on a fresh client.  On INVALID_SIZE, widen the buffer and
// retry -- the engine rejects buffers that are not a whole number of its
// periodic frames, and that is a sizing question, not a capability answer.
static HRESULT initOnce(IMMDevice* dev, const WAVEFORMATEX* fmt, REFERENCE_TIME per)
{
    IAudioClient* c = NULL;
    if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c)
        return E_FAIL;
    REFERENCE_TIME buf = per * 3;
    HRESULT hr = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, buf, per, fmt, NULL);
    if (hr == AUDCLNT_E_INVALID_SIZE || hr == AUDCLNT_E_BUFFER_TOO_LARGE ||
        hr == AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED) {
        c->Release();
        if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c)
            return E_FAIL;
        buf = per * 16;
        hr = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, buf, per, fmt, NULL);
        if (FAILED(hr)) {
            c->Release();
            if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c)
                return E_FAIL;
            // Last resort: minimum-size periodic buffer.
            hr = c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, per, per, fmt, NULL);
        }
    }
    if (SUCCEEDED(hr)) {
        UINT32 bs = 0;
        if (SUCCEEDED(c->GetBufferSize(&bs))) hr = S_OK; else hr = E_FAIL;
    }
    c->Release();
    return hr;
}

int main(int argc, char** argv)
{
    const char* filter = NULL;
    bool doCapture = false;
    for (int i = 1; i < argc; ++i) {
        if (_stricmp(argv[i], "capture") == 0) doCapture = true;
        else filter = argv[i];
    }

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { printf("CoInitializeEx 0x%08X\n", (unsigned)hr); return 1; }

    IMMDeviceEnumerator* en = NULL;
    hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                          __uuidof(IMMDeviceEnumerator), (void**)&en);
    if (FAILED(hr)) { printf("CoCreateInstance 0x%08X\n", (unsigned)hr); return 1; }

    IMMDeviceCollection* coll = NULL;
    if (FAILED(en->EnumAudioEndpoints(doCapture ? eCapture : eRender,
                                      DEVICE_STATE_ACTIVE, &coll))) {
        printf("EnumAudioEndpoints failed\n"); return 1;
    }
    UINT n = 0; coll->GetCount(&n);

    static const RateEnt kRates[] = {
        {   44100, "44.1k"  },
        {   48000, "48k"    },
        {   88200, "88.2k"  },
        {   96000, "96k"    },
        {  176400, "176.4k" },
        {  192000, "192k"   },
        {  352800, "352.8k" },
        {  384000, "384k"   },
        {  705600, "705.6k" },
        {  768000, "768k"   },
        { 1411200, "1.411M" },
        { 2822400, "2.822M" },  // DSD64
        { 5644800, "5.645M" },  // DSD128
        {11289600, "11.29M" },  // DSD256
        {22579200, "22.58M" },  // DSD512
    };
    static const Shape kShapes[] = {
        { "pcm16",     2, 16,  4, false, false },
        { "pcm24",     2, 24,  6, false, false },
        { "pcm32",     2, 32,  8, false, false },
        { "extf32",    2, 32,  8, true,  true  },
        { "pcm8",      2,  8,  2, false, false },
        { "pcm1align1",2,  1,  1, false, false },
        { "pcm1align2",2,  1,  2, false, false },
        { "extpcm24",  2, 24,  6, true,  false },
        // The EXTENSIBLE spellings of the low-depth shapes.  These are not
        // redundant with the WAVE_FORMAT_PCM rows above: for wBitsPerSample < 8
        // plain PCM is rejected client-side with E_INVALIDARG, so the PCM rows
        // say nothing at all about whether the driver takes 1-bit/8-bit DSD.
        { "extpcm1a2", 2,  1,  2, true,  false },
        { "extpcm1a1", 2,  1,  1, true,  false },
        { "extpcm8a2", 2,  8,  2, true,  false },
        { "extpcm8a1", 2,  8,  1, true,  false },
        { "extpcm32",  2, 32,  8, true,  false },
    };
    static const size_t NR = sizeof kRates / sizeof kRates[0];
    static const size_t NS = sizeof kShapes / sizeof kShapes[0];

    printf("EXCLUSIVE Initialize matrix -- %u active %s endpoints\n", n, doCapture ? "CAPTURE" : "render");
    printf("(every cell is a real Initialize HRESULT; IsFormatSupported is deliberately unused)\n\n");

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;

        wchar_t id[192] = L"", nm[256] = L"";
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) copyW(id, sizeof id / sizeof id[0], pid);
        CoTaskMemFree(pid);
        // argv is char*, endpoint id is wchar* -- match on the ASCII GUID portion only.
        if (filter) {
            char ascii[192]; size_t k = 0;
            for (k = 0; id[k] && k + 1 < sizeof ascii; ++k) ascii[k] = (char)id[k];
            ascii[k] = 0;
            if (!strstr(ascii, filter)) { dev->Release(); continue; }
        }
        {
            IPropertyStore* ps = NULL;
            if (SUCCEEDED(dev->OpenPropertyStore(STGM_READ, &ps)) && ps) {
                PROPVARIANT pv; PropVariantInit(&pv);
                if (SUCCEEDED(ps->GetValue(kPKEY_FriendlyName, &pv)) && pv.vt == VT_LPWSTR && pv.pwszVal)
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
        REFERENCE_TIME per = defPer ? defPer : 10000;

        printf("== [%u] %ls\n     %ls\n     period default=%lldus min=%lldus\n",
               i, nm[0] ? nm : L"(no friendly name)", id,
               (long long)defPer / 10000, (long long)minPer / 10000);

        printf("\n   %-11s", "rate\\shape");
        for (size_t s = 0; s < NS; ++s) printf(" %-11s", kShapes[s].label);
        printf("\n");

        int rowOk = 0;
        for (size_t r = 0; r < NR; ++r) {
            printf("   %-11s", kRates[r].nm);
            for (size_t s = 0; s < NS; ++s) {
                WAVEFORMATEXTENSIBLE x;
                buildFormat(x, kShapes[s], kRates[r].hz, kShapes[s].ext);
                HRESULT e = initOnce(dev, (const WAVEFORMATEX*)&x, per);
                printf(" %-11s", nameOf(e));
                if (SUCCEEDED(e)) ++rowOk;
            }
            printf("\n");
        }
        printf("   -> %d/%d cells accepted\n\n", rowOk, (int)(NR * NS));
        dev->Release();
    }

    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}