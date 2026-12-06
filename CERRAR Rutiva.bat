@echo off
title Cerrar Rutiva
echo.
echo   Cerrando Rutiva...
echo.
powershell -NoProfile -Command "Get-NetTCPConnection -LocalPort 8000 -State Listen -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess -Unique | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }"
powershell -NoProfile -Command "Stop-Process -Name cloudflared -Force -ErrorAction SilentlyContinue"
echo   Rutiva cerrado. Ya puedes cerrar esta ventana.
timeout /t 4 >nul
exit /b
