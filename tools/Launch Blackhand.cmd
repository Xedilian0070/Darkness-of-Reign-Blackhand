@echo off
setlocal
title Darkness of Reign. Blackhand. - Test 8
pushd "%~dp0" || goto missing
for %%F in (dkreign.exe ddraw.dll dark\graphics\SPRITES.FTG dark\deftxtex\Units.txt Tools\Focus.cs) do if not exist "%%F" goto incomplete
if not exist ".\save" mkdir ".\save"
echo %date% %time% Starting game (focus helper)>>".\Blackhand-launch.log"
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoLogo -NoProfile -NonInteractive -Command "$ErrorActionPreference='Stop'; Add-Type -Path '.\Tools\Focus.cs'; exit ([Blackhand]::Run())"
set "result=%errorlevel%"
echo %date% %time% Exit code %result%>>".\Blackhand-launch.log"
popd
if "%result%"=="0" exit /b 0
echo Game or focus helper returned %result%. If it closed unexpectedly, save both Blackhand logs.
echo Try Launch Blackhand Direct.cmd to isolate the optional helper.
pause
exit /b 1
:incomplete
popd
:missing
echo Install the Blackhand mod in your own working Dark Reign folder first.
pause
exit /b 1
