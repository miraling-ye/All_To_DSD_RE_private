@echo off
REM build flac2dsf.exe  (standalone, no dependencies)
setlocal
REM Compiler selection, first match wins:
REM   1. I:\mingw64  - standalone winlibs GCC 16.2.0 (current working toolchain)
REM   2. C:\msys64  - MSYS2 mingw64 GCC 15.2.0 (backend cc1plus.exe fails to load here)
REM   3. whatever g++ is on PATH
set CC=I:\mingw64\bin\g++.exe
if not exist "%CC%" set CC=C:\msys64\mingw64\bin\g++.exe
if not exist "%CC%" set CC=g++
echo using compiler: %CC%
if not exist build mkdir build
"%CC%" -O3 -std=c++17 -DNDEBUG -static -o build\flac2dsf.exe ^
    src\flac2dsf.cpp src\flacdec.cpp src\dsf.cpp src\web.cpp -lm -lws2_32 -lpsapi -ldbghelp -lole32 -luuid -fasynchronous-unwind-tables || exit /b 1
"%CC%" -O2 -std=c++17 -static -o build\flac2wav.exe tools\flac2wav.cpp src\flacdec.cpp -lm || exit /b 1
echo.
echo built:  build\flac2dsf.exe
endlocal
