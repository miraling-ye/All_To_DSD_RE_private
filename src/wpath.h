#pragma once
// Windows paths are UTF-16, but argv and the web UI hand us UTF-8. Every path in
// this program is kept as UTF-8 internally and converted only at the syscall
// boundary - otherwise a Chinese file name gets written with mojibake, and on a
// GBK system a narrow fopen() cannot even represent it.
#include <cstdio>
#include <string>
#include <windows.h>

inline std::wstring f2d_widen(const std::string& utf8) {
    if (utf8.empty()) return std::wstring();
    int n = MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(), (int)utf8.size(), nullptr, 0);
    if (n <= 0) return std::wstring();
    std::wstring w((size_t)n, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, utf8.c_str(), (int)utf8.size(), &w[0], n);
    return w;
}

// local code page (what a console gives us in argv) -> UTF-8
inline std::string f2d_fromLocalCp(const std::string& s) {
    if (s.empty()) return s;
    int n = MultiByteToWideChar(CP_ACP, 0, s.c_str(), (int)s.size(), nullptr, 0);
    if (n <= 0) return s;
    std::wstring w((size_t)n, L'\0');
    MultiByteToWideChar(CP_ACP, 0, s.c_str(), (int)s.size(), &w[0], n);
    int m = WideCharToMultiByte(CP_UTF8, 0, w.c_str(), n, nullptr, 0, nullptr, nullptr);
    if (m <= 0) return s;
    std::string u((size_t)m, '\0');
    WideCharToMultiByte(CP_UTF8, 0, w.c_str(), n, &u[0], m, nullptr, nullptr);
    return u;
}

inline std::string f2d_toLocalCp(const std::string& utf8) {
    std::wstring w = f2d_widen(utf8);
    if (w.empty()) return utf8;
    int m = WideCharToMultiByte(CP_ACP, 0, w.c_str(), (int)w.size(), nullptr, 0, nullptr, nullptr);
    if (m <= 0) return utf8;
    std::string s((size_t)m, '\0');
    WideCharToMultiByte(CP_ACP, 0, w.c_str(), (int)w.size(), &s[0], m, nullptr, nullptr);
    return s;
}

inline FILE* f2d_fopen(const std::string& utf8Path, const char* mode) {
    std::wstring w = f2d_widen(utf8Path);
    if (w.empty()) return nullptr;
    // widen the mode string too: _wfopen has no narrow-mode overload
    std::wstring wm;
    for (const char* m = mode; m && *m; ++m) wm += (wchar_t)(unsigned char)*m;
    return _wfopen(w.c_str(), wm.c_str());
}

inline int f2d_remove(const std::string& utf8Path) {
    std::wstring w = f2d_widen(utf8Path);
    if (w.empty()) return -1;
    return DeleteFileW(w.c_str()) ? 0 : -1;
}

inline int f2d_rename(const std::string& from, const std::string& to) {
    std::wstring a = f2d_widen(from), b = f2d_widen(to);
    if (a.empty() || b.empty()) return -1;
    return MoveFileExW(a.c_str(), b.c_str(), MOVEFILE_REPLACE_EXISTING) ? 0 : -1;
}

inline bool f2d_mkdir(const std::string& utf8Path) {
    std::wstring w = f2d_widen(utf8Path);
    if (w.empty()) return false;
    return CreateDirectoryW(w.c_str(), nullptr) != 0;
}

inline bool f2d_exists(const std::string& utf8Path) {
    std::wstring w = f2d_widen(utf8Path);
    if (w.empty()) return false;
    DWORD a = GetFileAttributesW(w.c_str());
    return a != INVALID_FILE_ATTRIBUTES;
}

// percent-encode for RFC 5987 filename*=
inline std::string f2d_pctEncode(const std::string& utf8) {
    static const char* hex = "0123456789ABCDEF";
    std::string o;
    for (unsigned char c : utf8) {
        if (isalnum(c) || c == '-' || c == '_' || c == '.' || c == '~') o += (char)c;
        else { o += '%'; o += hex[c >> 4]; o += hex[c & 15]; }
    }
    return o;
}

// ASCII-safe fallback for the plain filename= parameter
inline std::string f2d_asciiFallback(const std::string& utf8) {
    std::string o;
    for (unsigned char c : utf8) o += (c >= 0x20 && c < 0x7f && c != '"' && c != '\\') ? (char)c : '_';
    if (o.empty()) o = "download.dsf";
    return o;
}