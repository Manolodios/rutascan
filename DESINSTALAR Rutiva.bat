@echo off
setlocal EnableExtensions
title Rutiva - Desinstalador
cd /d "%~dp0"

echo.
echo   ==========================================================
echo      Rutiva  -  Quitar de Windows
echo   ==========================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\desinstalar_escritorio.ps1"

echo.
pause
exit /b
