<#
.SYNOPSIS
    Retire le tunnel IPsec FortiClient déployé par Intune et la clé de marquage.
    Commande de désinstallation de l'app Win32 (contexte System). Identique pour les méthodes A et B.
#>

# ============================ PARAMÈTRES À ADAPTER ============================
$TunnelName = 'VPN-CLIENT'                       # Même valeur que dans Install.ps1
$MarkerKey  = 'SOFTWARE\CLIENT\FortiClientVPN'   # Même valeur que dans Install.ps1
# ==============================================================================

if ($env:PROCESSOR_ARCHITEW6432 -and -not $env:FCT_RELAUNCHED) {
    $env:FCT_RELAUNCHED = '1'
    $ps64 = Join-Path $env:WINDIR 'sysnative\WindowsPowerShell\v1.0\powershell.exe'
    & $ps64 -ExecutionPolicy Bypass -NoProfile -NonInteractive -File $PSCommandPath
    exit $LASTEXITCODE
}

$LogFile = Join-Path $env:ProgramData 'Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log'
Start-Transcript -Path $LogFile -Append | Out-Null
Write-Host "===== Désinstallation - $(Get-Date -Format s) ====="

$base = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
    [Microsoft.Win32.RegistryHive]::LocalMachine,
    [Microsoft.Win32.RegistryView]::Registry64)
try {
    foreach ($sub in @("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName", $MarkerKey)) {
        $key = $base.OpenSubKey($sub)
        if ($key) {
            $key.Close()
            $base.DeleteSubKeyTree($sub, $false)
            Write-Host "Supprimé : HKLM\$sub"
        } else {
            Write-Host "Absent (rien à faire) : HKLM\$sub"
        }
    }
} finally { $base.Close() }

Stop-Transcript | Out-Null
exit 0
