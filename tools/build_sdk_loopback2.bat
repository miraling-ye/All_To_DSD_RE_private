@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d "%~dp0"
cl /nologo /EHsc /W3 sdk_loopback2.cpp /Fe:sdk_loopback2.exe /link ole32.lib uuid.lib
exit /b %errorlevel%
