# Intune Win32 custom detection (read-only). Detected = exit 0 + text on STDOUT.
# Checks the config version AND that the tunnel still exists.
$TunnelName    = 'VPN-CLIENT'  # Same value as Install.ps1
$ConfigVersion = '1.0'         # Same value as Install.ps1

$HKLM   = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
$Marker = $HKLM.OpenSubKey('SOFTWARE\FortiClientVPN-Intune')
$Tunnel = $HKLM.OpenSubKey("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName")

if ($Marker -and $Tunnel -and ($Marker.GetValue('ConfigVersion') -eq $ConfigVersion)) {
    Write-Output "FortiClient VPN config $ConfigVersion installed"
    exit 0
}
exit 1
