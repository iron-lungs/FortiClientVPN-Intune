# Free FortiClient VPN - IPsec tunnel deployment through Intune (Win32 app, System context)
# The script touches ONLY these keys:
#   HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<TunnelName>   .reg import
#   HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<OldSslName>   deleted, only if set
#   HKLM\SOFTWARE\FortiClientVPN-Intune                              marker read by the Intune detection

$TunnelName    = 'VPN-CLIENT'  # IPsec tunnel name, as shown in FortiClient
$OldSslName    = ''            # Name of the old SSL VPN profile to delete ('' = delete nothing)
$ConfigVersion = '1.0'         # Change it for every new config (same value in Detect.ps1)

# 64-bit PowerShell required: the Intune agent runs scripts in 32-bit, which would send
# the import to WOW6432Node. The "sysnative" path only exists as seen from a 32-bit process.
$ps64 = "$env:WINDIR\sysnative\WindowsPowerShell\v1.0\powershell.exe"
if (Test-Path $ps64) { & $ps64 -ExecutionPolicy Bypass -NoProfile -File $PSCommandPath; exit $LASTEXITCODE }

Start-Transcript "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log" -Append | Out-Null
function Quit([int]$Code, [string]$Msg) { Write-Host "[$Code] $Msg"; Stop-Transcript | Out-Null; exit $Code }

# Safeguard: names must be non-empty and contain no "\" (otherwise a parent key would be targeted)
if ([string]::IsNullOrWhiteSpace($TunnelName) -or $TunnelName.Contains('\')) { Quit 12 'Invalid TunnelName' }
if ($OldSslName.Contains('\')) { Quit 12 'Invalid OldSslName' }

if (-not (Test-Path "$env:ProgramFiles\Fortinet\FortiClient\FortiClient.exe")) { Quit 10 'FortiClient not found' }

# Safeguard: the .reg must contain ONLY the tunnel key (and its subkeys), and no deletion line
$RegFile = Join-Path $PSScriptRoot 'FCT-IPsec.reg'
$Allowed = "[HKEY_LOCAL_MACHINE\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName"
$Keys    = @(Get-Content -LiteralPath $RegFile | ForEach-Object { $_.Trim() } | Where-Object { $_.StartsWith('[') })
$Outside = @($Keys | Where-Object { $_ -ne "$Allowed]" -and -not $_.StartsWith("$Allowed\", 'OrdinalIgnoreCase') })
if ($Keys -notcontains "$Allowed]" -or $Outside.Count -gt 0) {
    Quit 12 "The .reg does not contain tunnel '$TunnelName' or contains other keys: $($Outside -join ' ')"
}

reg.exe import $RegFile /reg:64 2>&1 | Write-Host
if ($LASTEXITCODE -ne 0) { Quit 13 "reg import failed ($LASTEXITCODE)" }

$HKLM = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
if (-not [string]::IsNullOrWhiteSpace($OldSslName)) {
    $HKLM.DeleteSubKeyTree("SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\$OldSslName", $false)
    Write-Host "Old SSL profile '$OldSslName' deleted (if it existed)"
}
if (-not $HKLM.OpenSubKey("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName")) { Quit 14 'Tunnel missing after import' }

$HKLM.CreateSubKey('SOFTWARE\FortiClientVPN-Intune').SetValue('ConfigVersion', $ConfigVersion)
Quit 0 "Tunnel '$TunnelName' in place (config $ConfigVersion)"
