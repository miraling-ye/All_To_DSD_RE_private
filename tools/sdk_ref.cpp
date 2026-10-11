// sdk_ref.cpp -- independent WASAPI reference, built with the REAL Windows SDK
// headers and MSVC.  Its only job is to answer one question that the MinGW build
// cannot answer reliably, because that build hand-declares the WASAPI COM
// interfaces to work around broken mingw-w64 headers:
//
//   Is the 0x80004003 (E_POINTER) from IAudioClient::Initialize caused by our
//   hand-written vtable declarations, or by the machine / device / call shape?
//
// Nothing here is shared with src/flac2dsf.cpp.  If this program opens the FiiO
// speaker, the MinGW ABI is the bug.  If this program fails the same way, the
// environment or the call shape is.
//
// Build:  cl /nologo /EHsc /W3 sdk_ref.cpp /Fe:sdk_ref.exe /link ole32.lib uuid.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")

// Declared locally: pulling in devpkey.h drags in INITGUID plumbing we do not
// need.  Value verified against the SDK.
static const PROPERTYKEY kPKEY_FriendlyName =
    { { 0xa45c254e, 0xdf1c, 0x4efd, { 0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0 } }, 14 };

// ---------------------------------------------------------------- error names
static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x88890001: return "AUDCLNT_E_NOT_INITIALIZED";
    case 0x88890002: return "AUDCLNT_E_ALREADY_INITIALIZED";
    case 0x88890003: return "AUDCLNT_E_WRONG_ENDPOINT_TYPE";
    case 0x88890004: return "AUDCLNT_E_DEVICE_INVALIDATED";
    case 0x88890005: return "AUDCLNT_E_NOT_STOPPED";
    case 0x88890006: return "AUDCLNT_E_BUFFER_TOO_LARGE";
    case 0x88890007: return "AUDCLNT_E_OUT_OF_ORDER";
    case 0x88890008: return "AUDCLNT_E_UNSUPPORTED_FORMAT";
    case 0x88890009: return "AUDCLNT_E_INVALID_SIZE";
    case 0x8889000a: return "AUDCLNT_E_DEVICE_IN_USE";
    case 0x8889000b: return "AUDCLNT_E_BUFFER_OPERATION_PENDING";
    case 0x8889000c: return "AUDCLNT_E_THREAD_NOT_REGISTERED";
    case 0x8889000e: return "AUDCLNT_E_EXCLUSIVE_MODE_NOT_ALLOWED";
    case 0x8889000f: return "AUDCLNT_E_ENDPOINT_CREATE_FAILED";
    case 0x88890010: return "AUDCLNT_E_SERVICE_NOT_RUNNING";
    case 0x88890012: return "AUDCLNT_E_EXCLUSIVE_MODE_ONLY";
    case 0x88890013: return "AUDCLNT_E_BUFDURATION_PERIOD_NOT_EQUAL";
    case 0x88890014: return "AUDCLNT_E_EVENTHANDLE_NOT_SET";
    case 0x88890015: return "AUDCLNT_E_INCORRECT_BUFFER_SIZE";
    case 0x88890016: return "AUDCLNT_E_BUFFER_SIZE_ERROR";
    case 0x88890018: return "AUDCLNT_E_BUFFER_ERROR";
    case 0x88890019: return "AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED";
    case 0x88890020: return "AUDCLNT_E_INVALID_DEVICE_PERIOD";
    case 0x88890021: return "AUDCLNT_E_INVALID_STREAM_FLAG";
    case 0x88890022: return "AUDCLNT_E_ENDPOINT_OFFLOAD_NOT_CAPABLE";
    case 0x88890024: return "AUDCLNT_E_OFFLOAD_MODE_ONLY";
    case 0x88890025: return "AUDCLNT_E_NONOFFLOAD_MODE_ONLY";
    case 0x80070057: return "E_INVALIDARG";
    case 0x80004003: return "E_POINTER";
    case 0x8007000E: return "E_OUTOFMEMORY";
    case 0x80040154: return "CLASS_E_CLASSNOTAVAILABLE";
    case 0x80070006: return "E_HANDLE";
    default: break;
    }
    // Audio endpoint-specific (0x8889_00xx) that we did not spell out.
    if (((unsigned)h & 0xFFFFF000u) == 0x88890000u) return "AUDCLNT_E_(other)";
    return (SUCCEEDED(h)) ? "S_OK-ish" : "other failure";
}

static void report(const char* label, HRESULT h, bool ok, unsigned detail)
{
    printf("  %-38s 0x%08X  %-34s", label, (unsigned)h, nameOf(h));
    if (ok) printf("  buffersize=%u", detail);
    printf("\n");
}

static WAVEFORMATEX mkFormat(WORD tag, WORD ch, DWORD rate, WORD bits)
{
    WAVEFORMATEX w;
    ZeroMemory(&w, sizeof w);
    w.wFormatTag        = tag;
    w.nChannels         = ch;
    w.nSamplesPerSec    = rate;
    w.wBitsPerSample    = bits;
    w.nBlockAlign       = (WORD)(ch * bits / 8);
    w.nAvgBytesPerSec   = (DWORD)((UINT64)rate * (w.nBlockAlign ? w.nBlockAlign : 1));
    return w;
}

// Initialize may be called only once per client, so every attempt needs a
// freshly activated client.  Returns the Initialize HRESULT.
static HRESULT tryInit(IMMDevice* dev, const char* label,
                       AUDCLNT_SHAREMODE mode, DWORD flags,
                       REFERENCE_TIME per, REFERENCE_TIME buf,
                       const WAVEFORMATEX* fmt)
{
    IAudioClient* c = NULL;
    HRESULT hr = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c);
    if (FAILED(hr) || !c) {
        report(label, hr, false, 0);
        return hr;
    }
    hr = c->Initialize(mode, flags, per, buf, fmt, NULL);
    unsigned bs = 0;
    if (SUCCEEDED(hr)) c->GetBufferSize(&bs);
    report(label, hr, SUCCEEDED(hr) && bs != 0, bs);
    c->Release();
    return hr;
}

int main(int argc, char** argv)
{
    printf("== ground-truth constant values, as compiled by THIS compiler ==\n");
    printf("  AUDCLNT_E_INVALID_DEVICE_PERIOD      = 0x%08X\n", (unsigned)AUDCLNT_E_INVALID_DEVICE_PERIOD);
    printf("  AUDCLNT_E_UNSUPPORTED_FORMAT        = 0x%08X\n", (unsigned)AUDCLNT_E_UNSUPPORTED_FORMAT);
    printf("  AUDCLNT_E_EXCLUSIVE_MODE_NOT_ALLOWED = 0x%08X\n", (unsigned)AUDCLNT_E_EXCLUSIVE_MODE_NOT_ALLOWED);
    printf("  AUDCLNT_E_ENDPOINT_CREATE_FAILED    = 0x%08X\n", (unsigned)AUDCLNT_E_ENDPOINT_CREATE_FAILED);
    printf("  AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED   = 0x%08X\n", (unsigned)AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED);
    printf("  AUDCLNT_SHAREMODE_SHARED            = 0x%08X\n", (unsigned)AUDCLNT_SHAREMODE_SHARED);
    printf("  AUDCLNT_SHAREMODE_EXCLUSIVE         = 0x%08X\n", (unsigned)AUDCLNT_SHAREMODE_EXCLUSIVE);
    printf("  AUTOCONVERTPCM = 0x%08X   LOOPBACK = 0x%08X\n",
           (unsigned)AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM,
           (unsigned)AUDCLNT_STREAMFLAGS_LOOPBACK);
    printf("  sizeof(WAVEFORMATEX)=%u  sizeof(WAVEFORMATEXTENSIBLE)=%u\n",
           (unsigned)sizeof(WAVEFORMATEX), (unsigned)sizeof(WAVEFORMATEXTENSIBLE));

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { printf("CoInitializeEx failed 0x%08X\n", (unsigned)hr); return 1; }

    IMMDeviceEnumerator* en = NULL;
    hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                          __uuidof(IMMDeviceEnumerator), (void**)&en);
    if (FAILED(hr)) { printf("CoCreateInstance failed 0x%08X %s\n", (unsigned)hr, nameOf(hr)); return 1; }

    IMMDeviceCollection* coll = NULL;
    hr = en->EnumAudioEndpoints(eRender, DEVICE_STATE_ACTIVE, &coll);
    if (FAILED(hr)) { printf("EnumAudioEndpoints failed 0x%08X %s\n", (unsigned)hr, nameOf(hr)); return 1; }

    UINT n = 0;
    coll->GetCount(&n);
    printf("\n== %u active render endpoints ==\n", n);

    bool anySharedOk = false, anyExclOk = false;

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;

        wchar_t id[128] = {0};
        {   // real signature is GetId(LPWSTR*): the callee allocates the string
            LPWSTR pid = NULL;
            if (SUCCEEDED(dev->GetId(&pid)) && pid) wcsncpy_s(id, pid, _TRUNCATE);
            CoTaskMemFree(pid);
        }

        wchar_t nm[256] = {0};
        {
            IPropertyStore* ps = NULL;
            if (SUCCEEDED(dev->OpenPropertyStore(STGM_READ, &ps)) && ps) {
                PROPVARIANT pv; PropVariantInit(&pv);
                if (SUCCEEDED(ps->GetValue(kPKEY_FriendlyName, &pv)) &&
                    pv.vt == VT_LPWSTR && pv.pwszVal)
                    wcscpy_s(nm, pv.pwszVal);
                PropVariantClear(&pv);
                ps->Release();
            }
        }

        DWORD state = 0; dev->GetState(&state);
        printf("\n[%u] %ls\n     id=%ls\n     state=0x%lX\n", i, nm, id, (unsigned long)state);

        // --- mix format ------------------------------------------------------
        WAVEFORMATEX* mix = NULL;
        {
            IAudioClient* c = NULL;
            if (SUCCEEDED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) && c) {
                hr = c->GetMixFormat(&mix);
                if (SUCCEEDED(hr) && mix) {
                    printf("     mix: tag=0x%04X ch=%u rate=%u bits=%u align=%u\n",
                           mix->wFormatTag, mix->nChannels, mix->nSamplesPerSec,
                           mix->wBitsPerSample, mix->nBlockAlign);
                } else {
                    report("GetMixFormat", hr, false, 0);
                }
                c->Release();
            }
        }

        REFERENCE_TIME defPer = 0, minPer = 0;
        {
            IAudioClient* c = NULL;
            if (SUCCEEDED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) && c) {
                hr = c->GetDevicePeriod(&defPer, &minPer);
                printf("     device period: default=%lld us  min=%lld us\n",
                       (long long)defPer / 10000, (long long)minPer / 10000);
                c->Release();
            }
        }

        printf("  -- shared --\n");
        if (SUCCEEDED(tryInit(dev, "shared mixformat flags=0", AUDCLNT_SHAREMODE_SHARED, 0, 0, 0, mix)))
            anySharedOk = true;
        tryInit(dev, "shared nullformat flags=0",     AUDCLNT_SHAREMODE_SHARED, 0, 0, 0, NULL);
        tryInit(dev, "shared nullformat +AUTOCONVERT", AUDCLNT_SHAREMODE_SHARED,
                AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM, 0, 0, NULL);
        if (mix) tryInit(dev, "shared mixformat +AUTOCONVERT", AUDCLNT_SHAREMODE_SHARED,
                         AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM, 0, 0, mix);
        tryInit(dev, "shared nullformat +LOOPBACK", AUDCLNT_SHAREMODE_SHARED,
                AUDCLNT_STREAMFLAGS_LOOPBACK, 0, 0, NULL);

        printf("  -- exclusive, ordinary PCM first (sanity: is exclusive allowed at all?) --\n");
        if (mix) {
            // exclusive requires an explicit periodicity
            if (SUCCEEDED(tryInit(dev, "exclusive mixformat per=default", AUDCLNT_SHAREMODE_EXCLUSIVE,
                                  0, defPer, defPer, mix)))
                anyExclOk = true;
            tryInit(dev, "exclusive mixformat per=min", AUDCLNT_SHAREMODE_EXCLUSIVE,
                   0, minPer, minPer * 2, mix);
        }

        printf("  -- exclusive DSD --\n");
        static const DWORD kRate[] = { 2822400, 11289600, 5644800 };
        static const char* kRateName[] = { "DSD256", "DSD512", "DSD128" };
        for (int r = 0; r < 3; ++r) {
            char lbl[128];
            for (int bits = 1; bits <= 8; bits *= 8) {
                WAVEFORMATEX w = mkFormat(WAVE_FORMAT_PCM, 2, kRate[r], (WORD)bits);
                snprintf(lbl, sizeof lbl, "exclusive %s pcm bits=%d", kRateName[r], bits);
                HRESULT e1 = tryInit(dev, lbl, AUDCLNT_SHAREMODE_EXCLUSIVE, 0, defPer, defPer, &w);
                if (SUCCEEDED(e1)) anyExclOk = true;
            }
        }

        if (mix) CoTaskMemFree(mix);
        dev->Release();
    }

    coll->Release();
    en->Release();
    CoUninitialize();

    printf("\n== verdict ==\n");
    printf("  shared mode succeeded somewhere : %s\n", anySharedOk ? "YES" : "NO");
    printf("  exclusive mode succeeded somewhere: %s\n", anyExclOk ? "YES" : "NO");
    (void)argc; (void)argv;
    return 0;
}