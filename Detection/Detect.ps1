# Custom detection script for the Intune Win32 app (methods A and B).
# Detected  = exit 0 AND something written to STDOUT.
# Not found = no STDOUT output.
# Checks the marker version AND the presence of the tunnel: if the tunnel is
# deleted on the endpoint, a "Required" app is detected as missing and re-applied.
# Keep this file ASCII-only (Intune detection scripts must be UTF-8).

# ------------- SETTINGS (same values as Install.ps1) -------------
$TunnelName      = 'VPN-CLIENT'
$MarkerKey       = 'SOFTWARE\CLIENT\FortiClientVPN'
$ExpectedVersion = '1.0'
# ------------------------------------------------------------------

$base = [Microsoft.Win32.RegistryKey]::OpenBaseKey(
    [Microsoft.Win32.RegistryHive]::LocalMachine,
    [Microsoft.Win32.RegistryView]::Registry64)
try {
    $marker = $base.OpenSubKey($MarkerKey)
    $tunnel = $base.OpenSubKey("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName")

    if ($marker -and $tunnel -and ($marker.GetValue('ConfigVersion') -eq $ExpectedVersion)) {
        Write-Output "FortiClient VPN config $ExpectedVersion detected"
        exit 0
    }
    exit 1
} finally {
    $base.Close()
}
