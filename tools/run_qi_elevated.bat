@echo off
REM Elevated re-run of the interface differential.  If IAudioRenderClient /
REM IAudioCaptureClient appear only here, the fault was this process's token,
REM not the machine's audio stack.
set OUT=%~dp0qi_elevated.txt
echo RUN_OK > "%OUT%"
"H:\ALL_TO_DSD\tools\sdk_qi.exe" >> "%OUT%" 2>&1
echo EXITCODE=%errorlevel% >> "%OUT%"
exit /b 0