// sdk_excl.cpp -- what will this machine's render endpoints actually accept in
// exclusive mode?  Built against the real Windows SDK, so nothing here depends
// on our MinGW build.
//
// Three questions, in order of how much they block the DSD goal:
//   1. Is this process even eligible for exclusive mode?  (Windows grants it only
//      to members of the Administrators group.)
//   2. Which endpoint is the USB DAC?  Identify by endpoint id, not by name --
//      some drivers do not publish PKEY_Device_FriendlyName.
//   3. Which DSD rate x sample-shape does the driver say it supports?  We ask
//      with IsFormatSupported first, because that is a pure query: it does not
//      consume the device, so we can sweep the whole matrix cheaply.
//
// Build: cl /nologo /EHsc /W3 sdk_excl.cpp /Fe:sdk_excl.exe /link ole32.lib uuid.lib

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
    case 0x00000000: return "S_OK";
    case 0x00000001: return "S_FALSE";
    case 0x88890008: return "UNSUPPORTED_FORMAT";
    case 0x8889000e: return "EXCLUSIVE_MODE_NOT_ALLOWED";
    case 0x8889000f: return "ENDPOINT_CREATE_FAILED";
    case 0x88890020: return "INVALID_DEVICE_PERIOD";
    case 0x88890021: return "INVALID_STREAM_FLAG";
    case 0x80070057: return "E_INVALIDARG";
    case 0x80004003: return "E_POINTER";
    case 0x80070005: return "E_ACCESSDENIED";
    default: break;
    }
    return SUCCEEDED(h) ? "S_OK-ish" : "failure";
}

static bool isElevated()
{
    HANDLE tok = NULL;
    if (!OpenProcessToken(GetCurrentProcess(), TOKEN_QUERY, &tok)) return false;
    TOKEN_ELEVATION e; DWORD n = 0;
    bool ok = GetTokenInformation(tok, TokenElevation, &e, sizeof e, &n) ? !!e.TokenIsElevated : false;
    CloseHandle(tok);
    return ok;
}

static bool isAdminMember()
{
    // Exclusive mode requires membership in the Administrators group.  Use
    // CheckTokenMembership with a freshly enabled Administrators SID.
    SID_IDENTIFIER_AUTHORITY nt = { SECURITY_NT_AUTHORITY };
    PSID admins = NULL;
    if (!AllocateAndInitializeSid(&nt, 2, SECURITY_BUILTIN_DOMAIN_RID,
                                  DOMAIN_ALIAS_RID_ADMINS, 0, 0, 0, 0, 0, 0, &admins))
        return false;
    BOOL in = FALSE;
    CheckTokenMembership(NULL, admins, &in);
    FreeSid(admins);
    return in != FALSE;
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
    WORD tag;
    WORD ch;
    WORD bits;
    WORD align;
    bool  ieeeFloat;   // use WAVEFORMATEXTENSIBLE with IEEE_FLOAT subformat
};

static void buildExt(WAVEFORMATEXTENSIBLE& xe, const Shape& s, DWORD rate)
{
    ZeroMemory(&xe, sizeof xe);
    xe.Format.wFormatTag      = WAVE_FORMAT_EXTENSIBLE;
    xe.Format.nChannels       = s.ch;
    xe.Format.nSamplesPerSec  = rate;
    xe.Format.wBitsPerSample  = s.bits;
    xe.Format.nBlockAlign     = s.align;
    xe.Format.nAvgBytesPerSec = (DWORD)((UINT64)rate * (s.align ? s.align : 1));
    xe.Samples.wValidBitsPerSample = s.bits;
    xe.dwChannelMask = (s.ch == 1) ? 0x4 : 0x3;
    GUID sub;
    if (s.ieeeFloat) sub = KSDATAFORMAT_SUBTYPE_IEEE_FLOAT;
    else              sub = KSDATAFORMAT_SUBTYPE_PCM;
    xe.SubFormat = sub;
}

int main(int argc, char** argv)
{
    printf("== eligibility for exclusive mode ==\n");
    printf("  process elevated      : %s\n", isElevated() ? "YES" : "no");
    printf("  member of Administrators: %s\n", isAdminMember() ? "YES" : "no");
    if (!isAdminMember())
        printf("  -> Windows grants exclusive mode only to Administrators group members.\n");

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { printf("CoInitializeEx 0x%08X\n", (unsigned)hr); return 1; }

    IMMDeviceEnumerator* en = NULL;
    hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                          __uuidof(IMMDeviceEnumerator), (void**)&en);
    if (FAILED(hr)) { printf("CoCreateInstance 0x%08X %s\n", (unsigned)hr, nameOf(hr)); return 1; }

    IMMDeviceCollection* coll = NULL;
    // argv[1] == "capture" sweeps recording endpoints instead.  Compare the two
    // results to tell a global block apart from per-driver refusal.
    const bool doCapture = (argc > 1 && argv[1][0] == 'c');
    if (FAILED(en->EnumAudioEndpoints(doCapture ? eCapture : eRender,
                                      DEVICE_STATE_ACTIVE, &coll))) {
        printf("EnumAudioEndpoints failed\n"); return 1;
    }
    UINT n = 0; coll->GetCount(&n);
    printf("\n== %u active %s endpoints ==\n", n, doCapture ? "CAPTURE" : "render");

    // DSD rates.  NOTE: 2822400 Hz is DSD64, not DSD256.
    struct RateEnt { DWORD hz; const char* nm; };
    static const RateEnt kRates[] = {
        {  2822400, "DSD64"  },
        {  5644800, "DSD128" },
        { 11289600, "DSD256" },
        { 22579200, "DSD512" },
    };

    // Sample shapes.  align is in BYTES per frame and is deliberately decoupled
    // from bits/8, because DSD drivers disagree about the convention and the
    // previous sweep silently produced nBlockAlign==0 for the bits=1 case.
    static const Shape kShapes[] = {
        { "pcm  1bit a=ch",   WAVE_FORMAT_PCM, 2,  1, 2, false },
        { "pcm  1bit a=1",    WAVE_FORMAT_PCM, 2,  1, 1, false },
        { "pcm  8bit a=ch",   WAVE_FORMAT_PCM, 2,  8, 2, false },
        { "pcm  8bit a=1",    WAVE_FORMAT_PCM, 2,  8, 1, false },
        { "pcm 16bit a=4",    WAVE_FORMAT_PCM, 2, 16, 4, false },
        { "pcm 24bit a=6",    WAVE_FORMAT_PCM, 2, 24, 6, false },
        { "pcm 32bit a=8",    WAVE_FORMAT_PCM, 2, 32, 8, false },
        { "ext float 32",     WAVE_FORMAT_EXTENSIBLE, 2, 32,  8, true  },
        { "ext float 64",     WAVE_FORMAT_EXTENSIBLE, 2, 64, 16, true  },
    };

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;

        wchar_t nm[256] = L"", id[192] = L"";
        wchar_t guidbuf[80] = L"";
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) {
            copyW(id, sizeof id / sizeof id[0], pid);
            // pull the interface GUID out of "{0.0.0.00000000}.{xxxxxxxx-....}"
            const wchar_t* dot = wcschr(id, L'.');
            if (dot && wcschr(dot, L'{')) copyW(guidbuf, sizeof guidbuf / sizeof guidbuf[0], wcschr(dot, L'{'));
        }
        CoTaskMemFree(pid);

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

        DWORD state = 0; dev->GetState(&state);

        IAudioClient* c = NULL;
        if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c) {
            printf("\n[%u] %ls  -- Activate failed\n", i, nm);
            dev->Release(); continue;
        }

        WAVEFORMATEX* mix = NULL;
        hr = c->GetMixFormat(&mix);

        printf("\n[%u] %ls\n", i, nm[0] ? nm : L"(no friendly name)");
        printf("     endpoint id : %ls\n", id[0] ? id : L"(none)");
        if (guidbuf[0]) printf("     interface   : %ls\n", guidbuf);
        printf("     state       : 0x%lX\n", (unsigned long)state);
        if (SUCCEEDED(hr) && mix)
            printf("     mix         : tag=0x%04X ch=%u rate=%u bits=%u align=%u\n",
                   mix->wFormatTag, mix->nChannels, mix->nSamplesPerSec,
                   mix->wBitsPerSample, mix->nBlockAlign);
        else
            printf("     mix         : GetMixFormat 0x%08X %s\n", (unsigned)hr, nameOf(hr));

        REFERENCE_TIME defPer = 0, minPer = 0;
        c->GetDevicePeriod(&defPer, &minPer);
        printf("     period      : default=%lldus min=%lldus\n",
               (long long)defPer / 10000, (long long)minPer / 10000);

        // --- sweep: what does this driver accept? ---------------------------
        // Exclusive first.  A driver that cannot do exclusive at all answers
        // EXCLUSIVE_MODE_NOT_ALLOWED / ENDPOINT_CREATE_FAILED for every shape,
        // which is itself the answer.
        int exOK = 0, shOK = 0;
        printf("     --- IsFormatSupported sweep ---\n");
        for (size_t r = 0; r < sizeof kRates / sizeof kRates[0]; ++r) {
            for (size_t s = 0; s < sizeof kShapes / sizeof kShapes[0]; ++s) {
                const Shape& sh = kShapes[s];
                WAVEFORMATEX  pcm;
                WAVEFORMATEXTENSIBLE ext;
                const WAVEFORMATEX* probe;
                if (sh.tag == WAVE_FORMAT_EXTENSIBLE) {
                    buildExt(ext, sh, kRates[r].hz);
                    probe = (const WAVEFORMATEX*)&ext;
                } else {
                    ZeroMemory(&pcm, sizeof pcm);
                    pcm.wFormatTag      = sh.tag;
                    pcm.nChannels       = sh.ch;
                    pcm.nSamplesPerSec  = kRates[r].hz;
                    pcm.wBitsPerSample  = sh.bits;
                    pcm.nBlockAlign     = sh.align;
                    pcm.nAvgBytesPerSec = (DWORD)((UINT64)kRates[r].hz * (sh.align ? sh.align : 1));
                    probe = &pcm;
                }
                WAVEFORMATEX* closest = NULL;
                HRESULT e = c->IsFormatSupported(AUDCLNT_SHAREMODE_EXCLUSIVE, probe, &closest);
                if (closest) CoTaskMemFree(closest);
                if (SUCCEEDED(e)) {
                    printf("       EXCL OK  %-7s %s\n", kRates[r].nm, sh.label);
                    ++exOK;
                }
                closest = NULL;
                HRESULT s2 = c->IsFormatSupported(AUDCLNT_SHAREMODE_SHARED, probe, &closest);
                if (closest) CoTaskMemFree(closest);
                if (SUCCEEDED(s2)) ++shOK;
            }
        }
        printf("     sweep totals: EXCLUSIVE accepted %d/%d, SHARED accepted %d/%d\n",
               exOK, (int)(sizeof kRates / sizeof kRates[0]) * (int)(sizeof kShapes / sizeof kShapes[0]),
               shOK, (int)(sizeof kRates / sizeof kRates[0]) * (int)(sizeof kShapes / sizeof kShapes[0]));

        // Does the driver's own mix format work in exclusive?
        if (mix) {
            WAVEFORMATEX* closest = NULL;
            HRESULT e = c->IsFormatSupported(AUDCLNT_SHAREMODE_EXCLUSIVE, mix, &closest);
            if (closest) CoTaskMemFree(closest);
            printf("     mix-format in EXCLUSIVE: 0x%08X %s\n", (unsigned)e, nameOf(e));
        }

        if (mix) CoTaskMemFree(mix);
        c->Release();
        dev->Release();
    }

    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}
