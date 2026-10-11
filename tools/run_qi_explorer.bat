@echo off
REM Launched from Explorer instead of the agent shell.  Everything else about
REM this probe is identical to the runs that answered E_NOINTERFACE, so if the
REM data interfaces appear here, the fault is the launching context, not the
REM machine and not the code.
set OUT=%~dp0qi_from_explorer.txt
echo RUN_OK > "%OUT%"
"%~dp0sdk_qi.exe" >> "%OUT%" 2>&1
echo EXITCODE=%errorlevel% >> "%OUT%"
exit /b 0