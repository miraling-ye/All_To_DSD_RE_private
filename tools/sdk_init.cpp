// sdk_init.cpp -- the decisive exclusive-mode test.
//
// sdk_excl.cpp used IsFormatSupported, which is a pure query.  This file skips
// the query and calls IAudioClient::Initialize in AUDCLNT_SHAREMODE_EXCLUSIVE
// for real, on a freshly activated client per attempt, and prints the actual
// HRESULT.  Initialize is the call that actually reserves the device, so its
// error code is the authoritative answer to "can this process go exclusive".
//
// Three formats are submitted per endpoint:
//   A  the endpoint's own mix format, byte-for-byte as GetMixFormat returned it
//   B  48000 Hz / 2ch / 16-bit integer WAVEFORMATEX  -- the most boring format
//      that exists; if exclusive mode works anywhere at all, it works here
//   C  48000 Hz / 2ch / 32-bit IEEE float EXTENSIBLE  -- the usual desktop
//      exclusive format
// A failure on all three means the refusal is not about format.  A success on
// B but not A means the mix format itself is the problem.
//
// Build: cl /nologo /EHsc /W3 sdk_init.cpp /Fe:sdk_init.exe /link ole32.lib uuid.lib advapi32.lib

#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmdeviceapi.h>
#include <audioclient.h>
#include <stdio.h>
#include <string.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "uuid.lib")
#pragma comment(lib, "advapi32.lib")

static const PROPERTYKEY kPKEY_FriendlyName =
    { { 0xa45c254e, 0xdf1c, 0x4efd, { 0x80, 0x20, 0x67, 0xd1, 0x46, 0xa8, 0x50, 0xe0 } }, 14 };

// Full AUDCLNT_E_* table, taken from Audioclient.h 10.0.26100.0.  sdk_excl.cpp
// only knew four codes; when every endpoint answers the same thing we need to
// name every code that thing could be.
static const char* nameOf(HRESULT h)
{
    switch ((unsigned)h) {
    case 0x00000000: return "S_OK";
    case 0x00000001: return "S_FALSE";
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
    case 0x88890011: return "AUDCLNT_E_EVENTHANDLE_NOT_EXPECTED";
    case 0x88890012: return "AUDCLNT_E_EXCLUSIVE_MODE_ONLY";
    case 0x88890013: return "AUDCLNT_E_BUFDURATION_PERIOD_NOT_EQUAL";
    case 0x88890014: return "AUDCLNT_E_EVENTHANDLE_NOT_SET";
    case 0x88890015: return "AUDCLNT_E_INCORRECT_BUFFER_SIZE";
    case 0x88890016: return "AUDCLNT_E_BUFFER_SIZE_ERROR";
    case 0x88890017: return "AUDCLNT_E_CPUUSAGE_EXCEEDED";
    case 0x88890018: return "AUDCLNT_E_BUFFER_ERROR";
    case 0x88890019: return "AUDCLNT_E_BUFFER_SIZE_NOT_ALIGNED";
    case 0x88890020: return "AUDCLNT_E_INVALID_DEVICE_PERIOD";
    case 0x88890021: return "AUDCLNT_E_INVALID_STREAM_FLAG";
    case 0x88890022: return "AUDCLNT_E_ENDPOINT_OFFLOAD_NOT_CAPABLE";
    case 0x88890023: return "AUDCLNT_E_OUT_OF_OFFLOAD_RESOURCES";
    case 0x88890024: return "AUDCLNT_E_OFFLOAD_MODE_ONLY";
    case 0x88890025: return "AUDCLNT_E_NONOFFLOAD_MODE_ONLY";
    case 0x88890026: return "AUDCLNT_E_RESOURCES_INVALIDATED";
    case 0x88890027: return "AUDCLNT_E_RAW_MODE_UNSUPPORTED";
    case 0x88890028: return "AUDCLNT_E_ENGINE_PERIODICITY_LOCKED";
    case 0x88890029: return "AUDCLNT_E_ENGINE_FORMAT_LOCKED";
    case 0x88890030: return "AUDCLNT_E_HEADTRACKING_ENABLED";
    case 0x80004003: return "E_POINTER";
    case 0x80070005: return "E_ACCESSDENIED";
    case 0x80070057: return "E_INVALIDARG";
    case 0x80070006: return "E_HANDLE";
    case 0x800704DB: return "E_UNEXPECTED";
    default: break;
    }
    if ((unsigned)h == 0x88890003u) return "AUDCLNT_E_WRONG_ENDPOINT_TYPE";
    return "unmapped";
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

// ---- registry inspection -------------------------------------------------
// If a machine-wide policy disabled exclusive mode we want to see it rather
// than infer it from a failure code.
static void dumpKey(const char* path)
{
    HKEY k = NULL;
    if (RegOpenKeyExA(HKEY_LOCAL_MACHINE, path, 0, KEY_READ, &k) != ERROR_SUCCESS) {
        printf("  %-62s (absent)\n", path);
        return;
    }
    printf("  %s\n", path);
    DWORD n = 0;
    if (RegQueryInfoKeyA(k, NULL, NULL, NULL, NULL, NULL, NULL, &n, NULL, NULL, NULL, NULL)
        == ERROR_SUCCESS && n > 0) {
        for (DWORD i = 0; i < n; ++i) {
            char vb[512], vd[512]; DWORD cb = sizeof vb, cd = sizeof vd, type = 0;
            if (RegEnumValueA(k, i, vb, &cb, NULL, &type, (LPBYTE)vd, &cd) != ERROR_SUCCESS) continue;
            vd[cd < sizeof vd ? cd : sizeof vd - 1] = 0;
            printf("      [%lu] %-34s type=%lu  %s\n", i, vb, type, vd);
        }
    }
    if (n == 0) printf("      (no values)\n");
    RegCloseKey(k);
}

static void dumpPolicies()
{
    printf("== registry policy keys ==\n");
    dumpKey("SOFTWARE\\Policies\\Microsoft\\Windows\\Audio");
    dumpKey("SOFTWARE\\Policies\\Microsoft\\Multimedia\\Audio");
    dumpKey("SOFTWARE\\WOW6432Node\\Policies\\Microsoft\\Windows\\Audio");
    dumpKey("SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Audio");
}

// ---- format helpers ------------------------------------------------------
static void mkPcm16(WAVEFORMATEX& f, DWORD rate)
{
    ZeroMemory(&f, sizeof f);
    f.wFormatTag      = WAVE_FORMAT_PCM;
    f.nChannels       = 2;
    f.nSamplesPerSec  = rate;
    f.wBitsPerSample  = 16;
    f.nBlockAlign     = 4;
    f.nAvgBytesPerSec = rate * 4;
}

static void mkFloat32Ext(WAVEFORMATEXTENSIBLE& x, DWORD rate)
{
    ZeroMemory(&x, sizeof x);
    x.Format.wFormatTag      = WAVE_FORMAT_EXTENSIBLE;
    x.Format.nChannels       = 2;
    x.Format.nSamplesPerSec  = rate;
    x.Format.wBitsPerSample  = 32;
    x.Format.nBlockAlign     = 8;
    x.Format.nAvgBytesPerSec = rate * 8;
    x.Format.cbSize          = 22;
    x.Samples.wValidBitsPerSample = 32;
    x.dwChannelMask          = 0x3;
    x.SubFormat              = KSDATAFORMAT_SUBTYPE_IEEE_FLOAT;
}

static const char* guidStr(const GUID& g, char* buf, size_t cap)
{
    if (g == KSDATAFORMAT_SUBTYPE_PCM)              { strcpy_s(buf, cap, "PCM"); return buf; }
    if (g == KSDATAFORMAT_SUBTYPE_IEEE_FLOAT)       { strcpy_s(buf, cap, "IEEE_FLOAT"); return buf; }
    sprintf_s(buf, cap, "{%08lX-%04X-%04X}", g.Data1, g.Data2, g.Data3);
    return buf;
}

// One attempt: fresh IAudioClient, Initialize, report, tear down.
// bufferDur/per are in 100ns units.  0 means "let the engine decide", which is
// only legal in shared mode -- kept so the shared control case stays honest.
struct Attempt {
    const char* label;
    const WAVEFORMATEX* fmt;
    AUDCLNT_SHAREMODE share;
    REFERENCE_TIME bufferDur;
    REFERENCE_TIME periodicity;
    DWORD flags;
};

static void runAttempt(IMMDevice* dev, const Attempt& a)
{
    IAudioClient* c = NULL;
    HRESULT hr = dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c);
    if (FAILED(hr) || !c) {
        printf("       %-26s Activate failed 0x%08X %s\n", a.label, (unsigned)hr, nameOf(hr));
        return;
    }
    hr = c->Initialize(a.share, a.flags, a.bufferDur, a.periodicity, a.fmt, NULL);
    printf("       %-26s Initialize 0x%08X %s\n", a.label, (unsigned)hr, nameOf(hr));
    if (SUCCEEDED(hr)) {
        UINT32 bs = 0;
        HRESULT hb = c->GetBufferSize(&bs);
        printf("       %-26s   -> GetBufferSize 0x%08X %s = %u frames\n",
               "", (unsigned)hb, nameOf(hb), (unsigned)bs);
    }
    c->Release();
}

int main(int argc, char** argv)
{
    printf("== identity ==\n");
    printf("  process elevated        : %s\n", isElevated() ? "YES" : "no");
    printf("  member of Administrators: %s\n", isAdminMember() ? "YES" : "no");
    printf("  pid %lu\n", GetCurrentProcessId());

    dumpPolicies();

    HRESULT hr = CoInitializeEx(NULL, COINIT_MULTITHREADED);
    if (FAILED(hr)) { printf("CoInitializeEx 0x%08X\n", (unsigned)hr); return 1; }

    IMMDeviceEnumerator* en = NULL;
    hr = CoCreateInstance(__uuidof(MMDeviceEnumerator), NULL, CLSCTX_ALL,
                          __uuidof(IMMDeviceEnumerator), (void**)&en);
    if (FAILED(hr)) { printf("CoCreateInstance 0x%08X %s\n", (unsigned)hr, nameOf(hr)); return 1; }

    IMMDeviceCollection* coll = NULL;
    const bool doCapture = (argc > 1 && argv[1][0] == 'c');
    if (FAILED(en->EnumAudioEndpoints(doCapture ? eCapture : eRender,
                                      DEVICE_STATE_ACTIVE, &coll))) {
        printf("EnumAudioEndpoints failed\n"); return 1;
    }
    UINT n = 0; coll->GetCount(&n);
    printf("\n== %u active %s endpoints ==\n", n, doCapture ? "CAPTURE" : "render");

    WAVEFORMATEX   pcm16;
    WAVEFORMATEXTENSIBLE f32;
    mkPcm16(pcm16, 48000);
    mkFloat32Ext(f32, 48000);

    int anyExcl = 0;

    for (UINT i = 0; i < n; ++i) {
        IMMDevice* dev = NULL;
        if (FAILED(coll->Item(i, &dev)) || !dev) continue;

        wchar_t nm[256] = L"", id[192] = L"";
        LPWSTR pid = NULL;
        if (SUCCEEDED(dev->GetId(&pid)) && pid) { copyW(id, sizeof id / sizeof id[0], pid); }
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

        IAudioClient* probe = NULL;
        WAVEFORMATEX* mix = NULL;
        REFERENCE_TIME defPer = 0, minPer = 0;
        if (SUCCEEDED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&probe)) && probe) {
            probe->GetMixFormat(&mix);
            probe->GetDevicePeriod(&defPer, &minPer);
            probe->Release();
        }

        printf("\n[%u] %ls   state=0x%lX\n", i, nm[0] ? nm : L"(no friendly name)",
               (unsigned long)state);
        printf("     id       : %ls\n", id[0] ? id : L"(none)");
        printf("     period   : default=%lldus min=%lldus\n",
               (long long)defPer / 10000, (long long)minPer / 10000);
        if (mix) {
            printf("     mix      : tag=0x%04X ch=%u rate=%u bits=%u align=%u avg=%u cbSize=%u\n",
                   mix->wFormatTag, mix->nChannels, mix->nSamplesPerSec,
                   mix->wBitsPerSample, mix->nBlockAlign, mix->nAvgBytesPerSec, mix->cbSize);
            if (mix->wFormatTag == WAVE_FORMAT_EXTENSIBLE && mix->cbSize >= 22) {
                const WAVEFORMATEXTENSIBLE* x = (const WAVEFORMATEXTENSIBLE*)mix;
                char gb[64];
                printf("     mix.ext  : mask=0x%08lX validBits=%u subformat=%s\n",
                       (unsigned long)x->dwChannelMask, x->Samples.wValidBitsPerSample,
                       guidStr(x->SubFormat, gb, sizeof gb));
            }
        } else {
            printf("     mix      : (GetMixFormat failed)\n");
        }

        // Exclusive mode requires a non-zero periodicity.  Use the endpoint's
        // own default period and a 3x buffer, both rounded to whole frames.
        const REFERENCE_TIME per = defPer ? defPer : 10000;
        const REFERENCE_TIME buf = per * 3;

        printf("     --- Initialize(EXCLUSIVE) ---\n");
        Attempt at[3];
        at[0].label = "A mix fmt as-is";
        at[0].fmt = mix;
        at[0].share = AUDCLNT_SHAREMODE_EXCLUSIVE; at[0].bufferDur = buf; at[0].periodicity = per; at[0].flags = 0;
        at[1].label = "B 48k/2/16 pcm";
        at[1].fmt = &pcm16;
        at[1].share = AUDCLNT_SHAREMODE_EXCLUSIVE; at[1].bufferDur = buf; at[1].periodicity = per; at[1].flags = 0;
        at[2].label = "C 48k/2/32 float";
        at[2].fmt = (const WAVEFORMATEX*)&f32;
        at[2].share = AUDCLNT_SHAREMODE_EXCLUSIVE; at[2].bufferDur = buf; at[2].periodicity = per; at[2].flags = 0;

        for (int k = 0; k < 3; ++k) {
            if (!at[k].fmt) { printf("       %-26s (skipped, no format)\n", at[k].label); continue; }
            runAttempt(dev, at[k]);
        }

        // Shared control: proves the endpoint is alive and that our buffer math
        // is not what is being rejected.
        printf("     --- Initialize(SHARED) control ---\n");
        Attempt sh;
        sh.label = "D 48k/2/16 shared";
        sh.fmt = &pcm16;
        sh.share = AUDCLNT_SHAREMODE_SHARED; sh.bufferDur = 0; sh.periodicity = 0;
        sh.flags = AUDCLNT_STREAMFLAGS_AUTOCONVERTPCM;
        runAttempt(dev, sh);

        // Re-check whether any exclusive attempt actually landed.
        for (int k = 0; k < 3; ++k) {
            if (!at[k].fmt) continue;
            IAudioClient* c = NULL;
            if (FAILED(dev->Activate(__uuidof(IAudioClient), CLSCTX_ALL, NULL, (void**)&c)) || !c) continue;
            if (SUCCEEDED(c->Initialize(AUDCLNT_SHAREMODE_EXCLUSIVE, 0, buf, per, at[k].fmt, NULL))) ++anyExcl;
            c->Release();
        }

        if (mix) CoTaskMemFree(mix);
        dev->Release();
    }

    printf("\n== endpoints where ANY exclusive Initialize succeeded: %d ==\n", anyExcl);

    coll->Release();
    en->Release();
    CoUninitialize();
    return 0;
}