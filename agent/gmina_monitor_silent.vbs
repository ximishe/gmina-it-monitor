Set sh = CreateObject("Wscript.Shell")
sh.Run "powershell.exe -ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File """ & sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\GminaITMonitor\monitor.ps1""", 0, False
