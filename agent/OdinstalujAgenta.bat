@echo off
chcp 65001 >nul
title Deinstalator Gmina IT Monitor
echo ==========================================================
echo   Deinstalator Gmina IT Monitor (Czyszczenie testowe)
echo ==========================================================
echo.

powershell.exe -ExecutionPolicy Bypass -NoProfile -Command "$ErrorActionPreference='SilentlyContinue'; $tasks = Get-ScheduledTask | Where-Object { $_.TaskName -like 'GminaITMonitor*' }; if (-not $tasks) { Write-Host '[INFO] Nie znaleziono zadnych zadan GminaITMonitor.' -ForegroundColor Yellow } else { foreach ($t in $tasks) { try { Unregister-ScheduledTask -TaskName $t.TaskName -Confirm:$false -ErrorAction Stop; Write-Host ('[OK] Usunieto zadanie: ' + $t.TaskName + ' (Konto: ' + $t.Principal.UserId + ')') -ForegroundColor Green } catch { Write-Host ('[BLAD] Nie mozna usunac ' + $t.TaskName + ' (uruchom jako Administrator, jesli nalezy do SYSTEM)') -ForegroundColor Red } } }; foreach ($dir in @((Join-Path $env:LOCALAPPDATA 'GminaITMonitor'), (Join-Path $env:ProgramData 'GminaITMonitor'))) { if (Test-Path $dir) { try { Remove-Item -Path $dir -Recurse -Force -ErrorAction Stop; Write-Host ('[OK] Usunieto folder cache: ' + $dir) -ForegroundColor Green } catch { Write-Host ('[UWAGA] Brak uprawnien do usuniecia: ' + $dir) -ForegroundColor Yellow } } }; Write-Host ''; Write-Host 'Gotowe! Mozesz teraz zrobic gpupdate /force i przelogowac sie.' -ForegroundColor Cyan"

echo.
pause
