<#
.SYNOPSIS
    Gmina IT Monitor - Active Directory Bootstrap Launcher (Auto-Patcher)
.DESCRIPTION
    Lekki launcher wdrażany przez GPO (Zasady Grup Active Directory).
    Pobiera najnowszą wersję agenta (monitor.ps1) z serwera Ubuntu (Nginx)
    i uruchamia ją dyskretnie w tle. Umożliwia centralne, natychmiastowe
    aktualizowanie skryptu diagnostycznego na wszystkich stacjach roboczych.
#>

param(
    # Adres Twojego serwera Nginx na maszynie wirtualnej Ubuntu
    [string]$ServerUrl = "http://192.168.13.14/agent/monitor.ps1",
    [string]$LogUrl    = "http://192.168.13.14/api/heartbeat.php",
    [string]$CacheDir  = ""
)

function Send-BootstrapLog {
    param([string]$Status, [string]$Message)
    try {
        $isAdm = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        $body = @{
            type     = "agent_log"
            hostname = $env:COMPUTERNAME
            user     = $env:USERNAME
            is_admin = $isAdm
            stage    = "bootstrap"
            status   = $Status
            message  = $Message
        } | ConvertTo-Json -Compress
        $wcLog = New-Object System.Net.WebClient
        $wcLog.Encoding = [System.Text.Encoding]::UTF8
        $wcLog.Headers.Add("Content-Type", "application/json; charset=utf-8")
        $null = $wcLog.UploadString($LogUrl, "POST", $body)
    } catch {}
}

if ([string]::IsNullOrWhiteSpace($CacheDir)) {
    # Dla zalogowanego usera w AD: LocalAppData (100% praw zapisu bez admina)
    # Dla konta maszyny SYSTEM: ProgramData
    $CacheDir = if ($env:LOCALAPPDATA) { "$env:LOCALAPPDATA\GminaITMonitor" } else { "$env:ProgramData\GminaITMonitor" }
}

# Wymuszenie protokołów TLS 1.2 i TLS 1.1 dla starszych stacji z PowerShell 5.1
try {
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.SecurityProtocolType]::Tls12 -bor [System.Net.SecurityProtocolType]::Tls11 -bor [System.Net.SecurityProtocolType]::Tls
} catch {}

if (-not (Test-Path $CacheDir)) {
    New-Item -ItemType Directory -Force -Path $CacheDir | Out-Null
}

$localScript = Join-Path $CacheDir "monitor.ps1"
$tempScript  = Join-Path $CacheDir "monitor.tmp.ps1"
$etagFile    = Join-Path $CacheDir "monitor.etag"

# 1. Sprawdź nagłówek ETag / Last-Modified na serwerze (pobieraj tylko gdy plik się zmienił)
$needDownload = $true
$remoteTag = ""
try {
    $req = [System.Net.WebRequest]::Create($ServerUrl)
    $req.Method = "HEAD"
    $req.Timeout = 3000
    $resp = $req.GetResponse()
    $etag = $resp.Headers["ETag"]
    $lastMod = $resp.Headers["Last-Modified"]
    $len = $resp.ContentLength
    $resp.Close()

    $remoteTag = if ($etag) { $etag.Trim() } elseif ($lastMod) { "$lastMod|$len" } else { "" }
    if ((Test-Path $localScript) -and (Test-Path $etagFile) -and $remoteTag) {
        $localTag = (Get-Content -Path $etagFile -Raw -ErrorAction SilentlyContinue)
        if ($localTag -and ($localTag.Trim() -eq $remoteTag)) {
            $needDownload = $false
        }
    }
} catch {
    # Jeśli HEAD zawiedzie, przy braku lokalnego skryptu spróbuj pobrać normalnie
    if (Test-Path $localScript) { $needDownload = $false }
}

if ($needDownload) {
    try {
        $wc = New-Object System.Net.WebClient
        $wc.Encoding = [System.Text.Encoding]::UTF8
        $wc.Headers.Add("User-Agent", "GminaITMonitor-Bootstrap/2.0 ($env:COMPUTERNAME)")
        
        # Pobranie do pliku tymczasowego
        $wc.DownloadFile($ServerUrl, $tempScript)

        if ((Test-Path $tempScript) -and ((Get-Item $tempScript).Length -gt 1024)) {
            # Nadpisanie lokalnego skryptu tylko gdy pobrany plik jest poprawny
            Copy-Item -Path $tempScript -Destination $localScript -Force
            Remove-Item -Path $tempScript -Force -ErrorAction SilentlyContinue
            if ($remoteTag) {
                Set-Content -Path $etagFile -Value $remoteTag -Encoding ASCII -Force
            }
            Send-BootstrapLog -Status "OK" -Message "Pobrano nowa wersje monitor.ps1 ($remoteTag)"
        }
    } catch {
        Send-BootstrapLog -Status "ERROR" -Message ("Blad pobierania monitor.ps1: " + $_.Exception.Message)
        # W przypadku braku sieci lub niedostępności serwera, skrypt przechodzi do wykonania ostatniej lokalnej kopii
        if (Test-Path $tempScript) {
            Remove-Item -Path $tempScript -Force -ErrorAction SilentlyContinue
        }
    }
}

# 2. Wykonaj skrypt diagnostyczny w tle (bez widocznego okna konsoli)
if (Test-Path $localScript) {
    try {
        Start-Process -FilePath "powershell.exe" `
            -ArgumentList "-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$localScript`"" `
            -WindowStyle Hidden `
            -Wait
    } catch {
        Send-BootstrapLog -Status "ERROR" -Message ("Blad uruchomienia monitor.ps1: " + $_.Exception.Message)
    }
} else {
    Send-BootstrapLog -Status "ERROR" -Message "Brak lokalnego monitor.ps1 po probie pobrania"
}
