@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d "%~dp0"
cl /nologo /EHsc /W3 sdk_excl.cpp /Fe:sdk_excl.exe /link ole32.lib uuid.lib advapi32.lib
exit /b %errorlevel%
