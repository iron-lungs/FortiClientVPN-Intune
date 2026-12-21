# Removes the deployed tunnel and the marker. Uninstall command of the Win32 app (System context).
$TunnelName = 'VPN-CLIENT'  # Same value as in Install.ps1

$ps64 = "$env:WINDIR\sysnative\WindowsPowerShell\v1.0\powershell.exe"
if (Test-Path $ps64) { & $ps64 -ExecutionPolicy Bypass -NoProfile -File $PSCommandPath; exit $LASTEXITCODE }

# Safeguard: an empty name would target the whole Tunnels key (all IPsec tunnels)
if ([string]::IsNullOrWhiteSpace($TunnelName) -or $TunnelName.Contains('\')) { exit 12 }

$HKLM = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
$HKLM.DeleteSubKeyTree("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName", $false)
$HKLM.DeleteSubKeyTree('SOFTWARE\FortiClientVPN-Intune', $false)
exit 0
