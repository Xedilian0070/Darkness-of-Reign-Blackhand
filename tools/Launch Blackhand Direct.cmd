@echo off
setlocal
title Darkness of Reign. Blackhand. - direct launch
pushd "%~dp0" || exit /b 1
if not exist "dkreign.exe" goto missing
if not exist "ddraw.dll" goto missing
if not exist "save" mkdir "save"
echo %date% %time% Starting direct game>>".\Blackhand-launch.log"
start "" /wait ".\dkreign.exe"
set "result=%errorlevel%"
echo %date% %time% Direct game exit %result%>>".\Blackhand-launch.log"
popd
exit /b %result%
:missing
popd
echo Game executable or renderer missing.
pause
exit /b 1
