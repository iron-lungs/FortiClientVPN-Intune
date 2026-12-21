<#
.SYNOPSIS
    Déploie la configuration du tunnel IPsec du FortiClient VPN gratuit via FCConfig.exe.
    Méthode B (plan B si la PSK chiffrée du .reg ne passe pas d'un poste à l'autre).
    À packager en app Win32 Intune, installation en contexte System.

.DESCRIPTION
    1. Relance en PowerShell 64 bits si nécessaire.
    2. Vérifie FortiClient (présence, version 7.2.4+) et FCConfig.exe.
    3. Reporte l'import si un VPN FortiClient semble connecté (code 1618 = Intune réessaie).
    4. Ferme la console FortiClient (recommandé par Fortinet pour FCConfig).
    5. Lance : FCConfig.exe -m vpn -f <conf> -o import -i 1 -p <mot de passe>
    6. Contrôle que le tunnel est présent, supprime les anciens profils SSL, écrit le marqueur.

    ATTENTION : l'import peut remplacer TOUTES les connexions VPN existantes du client.

.NOTES
    Codes de sortie :
      0     succès
      10    FortiClient introuvable
      11    version de FortiClient trop ancienne
      12    fichier .conf absent ou mot de passe non renseigné
      14    tunnel absent du registre après import
      15    FCConfig.exe introuvable
      1618  VPN connecté, import reporté (code "Retry" par défaut dans Intune)
#>

# ============================ PARAMÈTRES À ADAPTER ============================
$TunnelName    = 'VPN-CLIENT'                      # Nom exact du tunnel dans le .conf
$ConfFile      = 'FCT-IPsec.conf'                  # Export FCConfig du poste de référence, à côté de ce script
$ConfPassword  = 'CHANGE_ME'                       # Mot de passe utilisé lors de l'export FCConfig
$ConfigVersion = '1.0'                             # À incrémenter à chaque changement de config
$MarkerKey     = 'SOFTWARE\CLIENT\FortiClientVPN'  # Identique dans Detect.ps1 et Uninstall.ps1
$MinVersion    = [version]'7.2.4'

# Report de l'import si un VPN FortiClient est connecté.
# À VALIDER sur un poste test : si l'adaptateur Fortinet reste "Up" même déconnecté,
# passe $DeferIfVpnUp à $false, sinon Intune réessaiera en boucle.
$DeferIfVpnUp    = $true
$VpnAdapterMatch = '*Fortinet*'                    # Filtre sur InterfaceDescription

# Anciens profils SSL VPN à supprimer s'ils survivent à l'import (chemins relatifs à HKLM).
$OldSslTunnelKeys = @()
# ==============================================================================

if ($env:PROCESSOR_ARCHITEW6432 -and -not $env:FCT_RELAUNCHED) {
    $env:FCT_RELAUNCHED = '1'
    $ps64 = Join-Path $env:WINDIR 'sysnative\WindowsPowerShell\v1.0\powershell.exe'
    & $ps64 -ExecutionPolicy Bypass -NoProfile -NonInteractive -File $PSCommandPath
    exit $LASTEXITCODE
}

$LogFile = Join-Path $env:ProgramData 'Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log'
Start-Transcript -Path $LogFile -Append | Out-Null
Write-Host "===== Méthode B (FCConfig) - config $ConfigVersion - $(Get-Date -Format s) ====="

function Stop-Script {
    param([int]$Code, [string]$Message)
    if ($Code -eq 0) { Write-Host "OK : $Message" } else { Write-Host "ERREUR ($Code) : $Message" }
    Stop-Transcript | Out-Null
    exit $Code
}
function Get-HKLM64 {
    [Microsoft.Win32.RegistryKey]::OpenBaseKey(
        [Microsoft.Win32.RegistryHive]::LocalMachine,
        [Microsoft.Win32.RegistryView]::Registry64)
}
function Test-Key64 {
    param([string]$SubKey)
    $base = Get-HKLM64
    try {
        $key = $base.OpenSubKey($SubKey)
        if ($key) { $key.Close(); return $true }
        return $false
    } finally { $base.Close() }
}
function Remove-Key64 {
    param([string]$SubKey)
    $base = Get-HKLM64
    try { $base.DeleteSubKeyTree($SubKey, $false) } finally { $base.Close() }
}
function Set-Marker64 {
    $base = Get-HKLM64
    try {
        $key = $base.CreateSubKey($MarkerKey)
        $key.SetValue('ConfigVersion', $ConfigVersion, [Microsoft.Win32.RegistryValueKind]::String)
        $key.SetValue('Method', 'FCConfig', [Microsoft.Win32.RegistryValueKind]::String)
        $key.SetValue('TunnelName', $TunnelName, [Microsoft.Win32.RegistryValueKind]::String)
        $key.SetValue('InstalledUtc', (Get-Date).ToUniversalTime().ToString('o'), [Microsoft.Win32.RegistryValueKind]::String)
        $key.Close()
    } finally { $base.Close() }
}

# --- 1. FortiClient, version, FCConfig ---
$FctDir   = Join-Path $env:ProgramFiles 'Fortinet\FortiClient'
$FctExe   = Join-Path $FctDir 'FortiClient.exe'
$FcConfig = Join-Path $FctDir 'FCConfig.exe'

if (-not (Test-Path -LiteralPath $FctExe)) { Stop-Script 10 "FortiClient introuvable : $FctExe" }
$vi = (Get-Item -LiteralPath $FctExe).VersionInfo
$FctVersion = [version]::new($vi.FileMajorPart, $vi.FileMinorPart, $vi.FileBuildPart)
Write-Host "FortiClient détecté : $FctVersion"
if ($FctVersion -lt $MinVersion) {
    Stop-Script 11 "FortiClient $FctVersion < $MinVersion : SAML sur IPsec non supporté."
}
if (-not (Test-Path -LiteralPath $FcConfig)) { Stop-Script 15 "FCConfig.exe introuvable : $FcConfig" }

# --- 2. Fichier de config et mot de passe ---
$ConfPath = Join-Path $PSScriptRoot $ConfFile
if (-not (Test-Path -LiteralPath $ConfPath)) { Stop-Script 12 "Fichier introuvable : $ConfPath" }
if ([string]::IsNullOrWhiteSpace($ConfPassword) -or $ConfPassword -eq 'CHANGE_ME') {
    Stop-Script 12 "Renseigne `$ConfPassword (mot de passe de l'export FCConfig)."
}

# --- 3. Ne pas couper un utilisateur connecté ---
if ($DeferIfVpnUp) {
    $up = Get-NetAdapter -IncludeHidden -ErrorAction SilentlyContinue |
          Where-Object { $_.InterfaceDescription -like $VpnAdapterMatch -and $_.Status -eq 'Up' }
    if ($up) {
        Stop-Script 1618 "VPN FortiClient connecté ($(@($up.Name) -join ', ')) : import reporté, Intune réessaiera."
    }
}

# --- 4. Fermer la console FortiClient ---
$gui = Get-Process -Name 'FortiClient' -ErrorAction SilentlyContinue
if ($gui) {
    $gui | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    Write-Host "Console FortiClient fermée."
}

# --- 5. Import FCConfig ---
$ArgLine = "-m vpn -f `"$ConfPath`" -o import -i 1 -p `"$ConfPassword`""
Write-Host "Exécution : FCConfig.exe -m vpn -f `"$ConfPath`" -o import -i 1 -p ********"
$proc = Start-Process -FilePath $FcConfig -ArgumentList $ArgLine -WorkingDirectory $FctDir `
                      -Wait -PassThru -WindowStyle Hidden
Write-Host "FCConfig code retour : $($proc.ExitCode)"

# --- 6. Contrôle, nettoyage, marquage ---
$TunnelKey = "SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName"
if (-not (Test-Key64 $TunnelKey)) {
    Stop-Script 14 "Tunnel absent après import : HKLM\$TunnelKey (vérifie le nom du tunnel, le mot de passe et le .conf)"
}

foreach ($old in $OldSslTunnelKeys) {
    if (Test-Key64 $old) { Remove-Key64 $old; Write-Host "Ancien profil supprimé : HKLM\$old" }
}

Set-Marker64
Stop-Script 0 "Tunnel '$TunnelName' importé, marqueur HKLM\$MarkerKey = $ConfigVersion"
