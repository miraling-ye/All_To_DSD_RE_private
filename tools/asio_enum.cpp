// asio_enum.cpp -- list the ASIO drivers installed on this machine and report
// what each one can actually do.  Built against the real Windows SDK.
//
// Why this exists: WASAPI exclusive output and WASAPI loopback capture are both
// refused by the audio engine on this box (verified with an independent
// SDK-built binary, so it is not a bug in our program).  ASIO bypasses the
// Windows audio engine entirely and is exclusive by construction, which makes
// it the remaining route to bit-perfect DSD output.  Before writing the output
// backend we need to know which driver is installed, how many channels it
// exposes, and which sample rates it will accept -- otherwise the DSD bit
// packing convention would be guesswork.
//
// Build: cl /nologo /EHsc asio_enum.cpp /Fe:asio_enum.exe /link ole32.lib

#define WIN32_LEAN_AND_MEAN
#define _WIN32_WINNT 0x0601
#include <windows.h>
#include <objbase.h>
#include <combaseapi.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

#pragma comment(lib, "ole32.lib")
#pragma comment(lib, "oleaut32.lib")

// ------------------------------------------------------------------ ASIO ABI
// The COM interface is stable and flat: IUnknown's three slots, then ASIO's
// methods in this exact order.  Calling it through a struct of function
// pointers is the documented usage -- every ASIO host does this.
typedef long ASIOError;

enum ASIOSampleRate {
    kAsioSampleRateCustom = 0,
    kAsioSampleRate32k = 1,  kAsioSampleRate44k = 2,  kAsioSampleRate48k = 3,
    kAsioSampleRate88k = 4,  kAsioSampleRate96k = 5,  kAsioSampleRate176k = 6,
    kAsioSampleRate192k = 7, kAsioSampleRate352k = 8, kAsioSampleRate384k = 9,
};

struct ASIOChannelInfo {
    long           channel;
    ASIOSampleRate type;
    char           name[32];
};

struct ASIOBufferInfo {
    long            isInput;
    long            isChannel;
    ASIOChannelInfo channelInfo;
    void*           buffer[2];
};

struct ASIOPos {
    long          ASIITimeStamp;
    long          AudioFrameOffset;
    unsigned long VideoFrameOffset;
};

struct IASIO {
    // IUnknown
    HRESULT  (STDMETHODCALLTYPE *QueryInterface)(void*, REFIID, void**);
    ULONG    (STDMETHODCALLTYPE *AddRef)(void*);
    ULONG    (STDMETHODCALLTYPE *Release)(void*);
    // ASIO
    void        (STDMETHODCALLTYPE *init)(void*);
    const char* (STDMETHODCALLTYPE *getDriverName)(void*);
    long        (STDMETHODCALLTYPE *getDriverVersion)(void*);
    ASIOError   (STDMETHODCALLTYPE *createBuffers)(void*, long, long, ASIOBufferInfo*);
    ASIOError   (STDMETHODCALLTYPE *controlPanel)(void*);
    ASIOError   (STDMETHODCALLTYPE *outputReady)(void*);
    double      (STDMETHODCALLTYPE *getSampleRate)(void*);
    ASIOError   (STDMETHODCALLTYPE *setSampleRate)(void*, double);
    long        (STDMETHODCALLTYPE *getChannels)(void*);
    ASIOError   (STDMETHODCALLTYPE *canSampleRate)(void*, double);
    ASIOError   (STDMETHODCALLTYPE *createClockSource)(void*, long);
    ASIOError   (STDMETHODCALLTYPE *setClockSource)(void*, long);
    long        (STDMETHODCALLTYPE *getSampleLatencies)(void*, long*, long*);
    ASIOError   (STDMETHODCALLTYPE *getLatencies)(void*, long*, long*);
    ASIOError   (STDMETHODCALLTYPE *createFile)(void*, const char*, long, double,
                                                void*, long, long);
    ASIOError   (STDMETHODCALLTYPE *setFileDone)(void*);
    ASIOError   (STDMETHODCALLTYPE *getSamplePosition)(void*, ASIOPos*);
    ASIOError   (STDMETHODCALLTYPE *getChannelInfo)(void*, ASIOChannelInfo*);
};

// Rates worth asking about: ordinary PCM for reference, then the DSD rates.
static const double kProbeRates[] = {
    44100.0, 48000.0, 88200.0, 96000.0, 176400.0, 192000.0,
    2822400.0,     // DSD64
    5644800.0,     // DSD128
    11289600.0,    // DSD256
    22579200.0,    // DSD512
};

// "{-xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx}" -> GUID.  Parsed by hand rather than
// via CLSIDFromString, which this SDK does not expose under our target version.
static bool parseGuid(const char* s, GUID* g)
{
    unsigned a, b, c, d, e;
    char t[64];
    size_t n = strlen(s);
    if (n < 38 || s[0] != '{') return false;
    memcpy(t, s + 1, 36); t[36] = 0;
    // A GUID is 8-4-4-4-12: five hex groups, the last one supplying 8 bytes.
    if (sscanf(t, "%x-%x-%x-%x-%x",
               &a, &b, &c, &d, &e) != 5)
        return false;
    g->Data1 = a;
    g->Data2 = (unsigned short)b;
    g->Data3 = (unsigned short)c;
    for (int i = 0; i < 8; ++i)
        g->Data4[i] = (unsigned char)((e >> (8 * (7 - i))) & 0xff);
    return true;
}

int main()
{
    printf("parsed-GUID self test: {12345678-1234-1234-1234-123456789abc} -> ");
    GUID t; if (parseGuid("{12345678-1234-1234-1234-123456789abc}", &t))
        printf("%08lX-%04X-%04X ok\n", (unsigned long)t.Data1, t.Data2, t.Data3);
    else printf("FAILED\n");
    HKEY hk = NULL;
    if (RegOpenKeyExA(HKEY_LOCAL_MACHINE, "SOFTWARE\\ASIO", 0, KEY_READ, &hk) != ERROR_SUCCESS) {
        printf("no HKLM\\SOFTWARE\\ASIO key -- no ASIO driver is installed.\n\n");
        printf("Install the vendor USB DAC driver package.  For the FiiO M series that\n"
               "is the 'FiiO USB DAC Driver', which registers 'FiiO ASIO Driver'.\n"
               "The WDM/KS driver already present on this box does NOT register ASIO.\n");
        return 2;
    }

    DWORD nValues = 0, nNames = 0, cbNames = 0;
    RegGetValueA(hk, NULL, NULL, RRF_RT_ANY, NULL, NULL, &nValues);
    if (nValues == 0) {
        printf("  (none)\n\n");
        printf("HKLM\\SOFTWARE\\ASIO exists but holds no drivers.\n"
               "Install the vendor USB DAC driver package -- for the FiiO M series that is the\n"
               "'FiiO USB DAC Driver', which registers 'FiiO ASIO Driver'.  The WDM/KS\n"
               "driver already on this box (oem164.inf) does NOT register ASIO.\n"
               "Re-run this tool afterwards; it prints the channel count and every sample\n"
               "rate the driver accepts, which is what the DSD backend needs.\n");
        CoUninitialize();
        RegCloseKey(hk);
        return 2;
    }

    printf("== installed ASIO drivers ==\n");
    CoInitializeEx(NULL, COINIT_MULTITHREADED);

    for (DWORD i = 0;; ++i) {
        char nm[256] = {0};
        char clsid[64] = {0};
        DWORD vt = 0, cb = sizeof clsid;
        if (RegEnumValueA(hk, i, nm, NULL, NULL, &vt, (LPBYTE)clsid, &cb) != ERROR_SUCCESS)
            break;

        printf("\n[%u] %s\n    CLSID {%s}\n", i, nm, clsid);

        GUID g;
        if (!parseGuid(clsid, &g)) { printf("    bad CLSID string: %s\n", clsid); continue; }

        void* raw = NULL;
        HRESULT hr = CoCreateInstance(g, NULL, CLSCTX_ALL, IID_NULL, &raw);
        if (FAILED(hr) || !raw) {
            printf("    CoCreateInstance 0x%08X -- cannot load\n", (unsigned)hr);
            continue;
        }
        IASIO* asio = (IASIO*)raw;
        asio->init(raw);

        const char* dname = asio->getDriverName(raw);
        long        dver  = asio->getDriverVersion(raw);
        long        nch   = asio->getChannels(raw);
        double      cur   = asio->getSampleRate(raw);

        printf("    driver   : %s\n", dname ? dname : "(null)");
        printf("    version  : %ld\n", dver);
        printf("    channels : %ld\n", nch);
        printf("    rate now : %.0f Hz\n", cur);

        printf("    channels :");
        for (long c = 0; c < nch; ++c) {
            ASIOChannelInfo ci;
            memset(&ci, 0, sizeof ci);
            ci.channel = c;
            if (asio->getChannelInfo(raw, &ci) == 0) printf(" [%ld]%s", c, ci.name);
        }
        printf("\n    accepts  :");
        int any = 0;
        for (size_t k = 0; k < sizeof kProbeRates / sizeof kProbeRates[0]; ++k) {
            if (asio->canSampleRate(raw, kProbeRates[k]) == 0) { printf(" %.0f", kProbeRates[k]); any = 1; }
        }
        if (!any) printf(" (none of the probed rates)");
        printf("\n");

        asio->Release(raw);
    }
    CoUninitialize();
    RegCloseKey(hk);
    return 0;
}



