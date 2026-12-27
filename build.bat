@echo off
REM build flac2dsf.exe  (standalone, zero external runtime dependencies, with hardware acceleration)
setlocal
set CC=
where g++ >nul 2>nul && set CC=g++
if "%CC%"=="" if exist "D:\Dev\Runtimes\MSYS2\mingw64\bin\g++.exe" set CC=D:\Dev\Runtimes\MSYS2\mingw64\bin\g++.exe
if "%CC%"=="" if exist "I:\mingw64\bin\g++.exe" set CC=I:\mingw64\bin\g++.exe
if "%CC%"=="" set CC=g++
echo using compiler: %CC%
if not exist build mkdir build
"%CC%" -O3 -std=c++17 -DNDEBUG -static -o build\flac2dsf.exe ^
    src\flac2dsf.cpp src\flacdec.cpp src\dsf.cpp src\web.cpp src\hw_accel.cpp ^
    -lm -lws2_32 -lpsapi -ldbghelp -lole32 -luuid -fasynchronous-unwind-tables || exit /b 1
if exist tools\flac2wav.cpp (
    "%CC%" -O2 -std=c++17 -static -o build\flac2wav.exe tools\flac2wav.cpp src\flacdec.cpp -lm || exit /b 1
)
echo.
echo built:  build\flac2dsf.exe
endlocal
