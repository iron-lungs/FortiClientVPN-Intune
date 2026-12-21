# Retire le tunnel déployé et le marqueur. Commande de désinstallation de l'app Win32 (contexte Système).
$TunnelName = 'VPN-CLIENT'  # Même valeur que dans Install.ps1

$ps64 = "$env:WINDIR\sysnative\WindowsPowerShell\v1.0\powershell.exe"
if (Test-Path $ps64) { & $ps64 -ExecutionPolicy Bypass -NoProfile -File $PSCommandPath; exit $LASTEXITCODE }

# Garde-fou : un nom vide viserait la clé Tunnels entière (tous les tunnels IPsec)
if ([string]::IsNullOrWhiteSpace($TunnelName) -or $TunnelName.Contains('\')) { exit 12 }

$HKLM = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
$HKLM.DeleteSubKeyTree("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName", $false)
$HKLM.DeleteSubKeyTree('SOFTWARE\FortiClientVPN-Intune', $false)
exit 0
