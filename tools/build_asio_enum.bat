@echo off
call "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Auxiliary\Build\vcvars64.bat" >nul 2>&1
cd /d "%~dp0"
cl /nologo /EHsc /W3 asio_enum.cpp /Fe:asio_enum.exe /link ole32.lib advapi32.lib
exit /b %errorlevel%
