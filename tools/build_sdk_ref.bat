@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
if errorlevel 1 (
  echo vcvars64 FAILED
  exit /b 1
)
cd /d "%~dp0"
cl /nologo /EHsc /W3 /DUNICODE /D_UNICODE sdk_ref.cpp /Fe:sdk_ref.exe /link ole32.lib uuid.lib
exit /b %errorlevel%