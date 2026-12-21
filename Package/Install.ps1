# FortiClient VPN gratuit - déploiement du tunnel IPsec par Intune (app Win32, contexte Système)
# Le script ne touche QUE ces clés :
#   HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<TunnelName>   import du .reg
#   HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<OldSslName>   suppression, seulement si renseigné
#   HKLM\SOFTWARE\FortiClientVPN-Intune                              marqueur lu par la détection Intune

$TunnelName    = 'VPN-CLIENT'  # Nom du tunnel IPsec, tel qu'il apparaît dans FortiClient
$OldSslName    = ''            # Nom de l'ancien profil SSL VPN à supprimer ('' = ne rien supprimer)
$ConfigVersion = '1.0'         # À changer à chaque nouvelle config (même valeur dans Detect.ps1)

# PowerShell 64 bits obligatoire : l'agent Intune lance les scripts en 32 bits, ce qui enverrait
# l'import dans WOW6432Node. Le chemin "sysnative" n'existe que vu d'un processus 32 bits.
$ps64 = "$env:WINDIR\sysnative\WindowsPowerShell\v1.0\powershell.exe"
if (Test-Path $ps64) { & $ps64 -ExecutionPolicy Bypass -NoProfile -File $PSCommandPath; exit $LASTEXITCODE }

Start-Transcript "$env:ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log" -Append | Out-Null
function Quit([int]$Code, [string]$Msg) { Write-Host "[$Code] $Msg"; Stop-Transcript | Out-Null; exit $Code }

# Garde-fou : noms non vides et sans "\" (sinon on viserait une clé parente)
if ([string]::IsNullOrWhiteSpace($TunnelName) -or $TunnelName.Contains('\')) { Quit 12 'TunnelName invalide' }
if ($OldSslName.Contains('\')) { Quit 12 'OldSslName invalide' }

if (-not (Test-Path "$env:ProgramFiles\Fortinet\FortiClient\FortiClient.exe")) { Quit 10 'FortiClient absent' }

# Garde-fou : le .reg ne doit contenir QUE la clé du tunnel (et ses sous-clés), aucune ligne de suppression
$RegFile = Join-Path $PSScriptRoot 'FCT-IPsec.reg'
$Allowed = "[HKEY_LOCAL_MACHINE\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName"
$Keys    = @(Get-Content -LiteralPath $RegFile | ForEach-Object { $_.Trim() } | Where-Object { $_.StartsWith('[') })
$Outside = @($Keys | Where-Object { $_ -ne "$Allowed]" -and -not $_.StartsWith("$Allowed\", 'OrdinalIgnoreCase') })
if ($Keys -notcontains "$Allowed]" -or $Outside.Count -gt 0) {
    Quit 12 "Le .reg ne contient pas le tunnel '$TunnelName' ou contient d'autres clés : $($Outside -join ' ')"
}

reg.exe import $RegFile /reg:64 2>&1 | Write-Host
if ($LASTEXITCODE -ne 0) { Quit 13 "reg import en échec ($LASTEXITCODE)" }

$HKLM = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', 'Registry64')
if (-not [string]::IsNullOrWhiteSpace($OldSslName)) {
    $HKLM.DeleteSubKeyTree("SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\$OldSslName", $false)
    Write-Host "Ancien profil SSL '$OldSslName' supprimé (s'il existait)"
}
if (-not $HKLM.OpenSubKey("SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName")) { Quit 14 'Tunnel absent après import' }

$HKLM.CreateSubKey('SOFTWARE\FortiClientVPN-Intune').SetValue('ConfigVersion', $ConfigVersion)
Quit 0 "Tunnel '$TunnelName' en place (config $ConfigVersion)"
