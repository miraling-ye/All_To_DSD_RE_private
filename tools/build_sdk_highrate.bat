@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d "%~dp0"
cl /nologo /EHsc /W3 sdk_highrate.cpp /Fe:sdk_highrate.exe /link ole32.lib uuid.lib
exit /b %errorlevel%
