@echo off
title iCON Flutter test
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Run-FlutterEmulatorTests.ps1"
echo.
pause
