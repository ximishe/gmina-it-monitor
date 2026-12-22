@echo off
chcp 65001 >nul
title Test Gmina IT Monitor (192.168.13.14)
echo ==========================================================
echo   Pobieranie agenta z http://192.168.13.14/agent/monitor.ps1
echo ==========================================================
set "TMP_SCRIPT=%TEMP%\gmina_test_monitor.ps1"
powershell.exe -ExecutionPolicy Bypass -NoProfile -Command "try { (New-Object System.Net.WebClient).DownloadFile('http://192.168.13.14/agent/monitor.ps1', $env:TMP_SCRIPT); exit 0 } catch { Write-Host '[BLAD POBIERANIA]' $_.Exception.Message -ForegroundColor Red; exit 1 }"
if errorlevel 1 (
    echo.
    pause
    exit /b 1
)
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%TMP_SCRIPT%"
del /f /q "%TMP_SCRIPT%" >nul 2>&1
echo.
pause
