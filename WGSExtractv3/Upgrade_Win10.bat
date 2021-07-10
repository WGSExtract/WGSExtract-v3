@echo off
REM WGS Extract v3 release
REM Copyright (c) 2021 Randy Harr
REM

REM For Win10, need initial CygWin support that comes with installer. It will then run the
REM   Upgrade_UbuntuLinux.sh command to do the remaining installation required in v3
echo Running Win10 Installer for WGS Extract v3 before doing upgrade
call Install_Win10.bat
