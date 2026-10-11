# restart_audio_services.ps1
# Repair attempt for the WASAPI endpoint stack.
#
# Symptom being repaired: IMMDevice::Activate(IAudioClient) succeeds and that
# client answers GetMixFormat / Initialize / GetBufferSize / Start with S_OK,
# but QueryInterface(IAudioRenderClient) and QueryInterface(IAudioCaptureClient)
# return E_NOINTERFACE on every render and capture endpoint on this host.  The
# control surface works and the data path does not exist, which is what a stuck
# audio engine looks like after driver install/uninstall churn.
#
# This restarts the two services that own endpoint enumeration.  It interrupts
# all audio for a few seconds and does not change any of the user's settings.

$ErrorActionPreference = 'Continue'
$out = 'H:\ALL_TO_DSD\tools\audio_service_restart.txt'
"RUN $(Get-Date -Format o)" | Set-Content -Path $out -Encoding UTF8

function Log($m) { $m | Add-Content -Path $out -Encoding UTF8 }

Log ("running as      : " + [Security.Principal.WindowsIdentity]::GetCurrent().Name)
$adm = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
Log ("is admin        : " + $adm.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator))

foreach ($svc in @('Audiosrv', 'AudioEndpointBuilder')) {
    Log ""
    Log "== $svc"
    $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if (-not $s) { Log "   service not found"; continue }
    Log ("   before        : " + $s.Status)
    try {
        if ($s.Status -ne 'Stopped') {
            Stop-Service -Name $svc -Force -ErrorAction Stop
            Log "   stopped       : ok"
        } else {
            Log "   already stopped"
        }
    } catch { Log ("   stop failed   : " + $_.Exception.Message) }
}

Start-Sleep -Seconds 2

foreach ($svc in @('AudioEndpointBuilder', 'Audiosrv')) {
    try {
        Start-Service -Name $svc -ErrorAction Stop
        Log ("started         : $svc ok")
    } catch { Log ("start failed    : $svc " + $_.Exception.Message) }
}

Start-Sleep -Seconds 3

foreach ($svc in @('AudioEndpointBuilder', 'Audiosrv')) {
    $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
    if ($s) { Log ("   after         : $svc = " + $s.Status) }
}

Log ""
Log "== re-running sdk_qi.exe against the restarted stack =="
Log (& 'H:\ALL_TO_DSD\tools\sdk_qi.exe' 2>&1 | Out-String)

Log "DONE $(Get-Date -Format o)"