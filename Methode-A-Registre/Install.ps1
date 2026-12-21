<#
.SYNOPSIS
    Déploie la configuration du tunnel IPsec du FortiClient VPN gratuit par import registre.
    Méthode A - à packager en app Win32 Intune, installation en contexte System.

.DESCRIPTION
    1. Relance le script en PowerShell 64 bits si l'IME Intune l'a lancé en 32 bits
       (sinon l'écriture HKLM part dans WOW6432Node).
    2. Vérifie la présence de FortiClient et sa version (SAML IPsec = 7.2.4+ en IKEv2).
    3. Vérifie que le .reg contient bien le tunnel attendu.
    4. Importe le .reg dans la vue 64 bits du registre.
    5. Supprime les anciens profils SSL VPN listés.
    6. Contrôle que le tunnel est présent, puis écrit la clé de marquage (détection Intune).

    Log : C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log
    (ce dossier est récupéré par "Collect diagnostics" dans Intune).

.NOTES
    Codes de sortie :
      0   succès
      10  FortiClient introuvable
      11  version de FortiClient trop ancienne
      12  fichier .reg absent ou ne contenant pas le tunnel attendu
      13  échec de reg.exe import
      14  tunnel absent du registre après import
#>

# ============================ PARAMÈTRES À ADAPTER ============================
$TunnelName    = 'VPN-CLIENT'                      # Nom exact du tunnel (sous-clé de ...\IPSec\Tunnels)
$RegFile       = 'FCT-IPsec.reg'                   # Export du poste de référence, à côté de ce script
$ConfigVersion = '1.0'                             # À incrémenter à chaque changement de config
$MarkerKey     = 'SOFTWARE\CLIENT\FortiClientVPN'  # Clé de marquage (remplace CLIENT) - identique dans Detect.ps1 et Uninstall.ps1
$MinVersion    = [version]'7.2.4'                  # SAML sur IPsec : FortiClient 7.2.4 minimum

# Anciens profils SSL VPN à supprimer, chemins RELATIFS à HKLM.
# Récupère le chemin exact dans regedit sur le poste de référence. Exemple :
# $OldSslTunnelKeys = @('SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\Ancien-Profil-SSL')
$OldSslTunnelKeys = @()
# ==============================================================================

# --- Relance en 64 bits si nécessaire (IME = processus 32 bits) ---
if ($env:PROCESSOR_ARCHITEW6432 -and -not $env:FCT_RELAUNCHED) {
    $env:FCT_RELAUNCHED = '1'
    $ps64 = Join-Path $env:WINDIR 'sysnative\WindowsPowerShell\v1.0\powershell.exe'
    & $ps64 -ExecutionPolicy Bypass -NoProfile -NonInteractive -File $PSCommandPath
    exit $LASTEXITCODE
}

$LogFile = Join-Path $env:ProgramData 'Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log'
Start-Transcript -Path $LogFile -Append | Out-Null
Write-Host "===== Méthode A (registre) - config $ConfigVersion - $(Get-Date -Format s) ====="

function Stop-Script {
    param([int]$Code, [string]$Message)
    if ($Code -eq 0) { Write-Host "OK : $Message" } else { Write-Host "ERREUR ($Code) : $Message" }
    Stop-Transcript | Out-Null
    exit $Code
}

# --- Accès registre forcé en vue 64 bits ---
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
        $key.SetValue('Method', 'Registry', [Microsoft.Win32.RegistryValueKind]::String)
        $key.SetValue('TunnelName', $TunnelName, [Microsoft.Win32.RegistryValueKind]::String)
        $key.SetValue('InstalledUtc', (Get-Date).ToUniversalTime().ToString('o'), [Microsoft.Win32.RegistryValueKind]::String)
        $key.Close()
    } finally { $base.Close() }
}

# --- 1. FortiClient présent et version suffisante ---
$FctDir = Join-Path $env:ProgramFiles 'Fortinet\FortiClient'
$FctExe = Join-Path $FctDir 'FortiClient.exe'
if (-not (Test-Path -LiteralPath $FctExe)) { Stop-Script 10 "FortiClient introuvable : $FctExe" }

$vi = (Get-Item -LiteralPath $FctExe).VersionInfo
$FctVersion = [version]::new($vi.FileMajorPart, $vi.FileMinorPart, $vi.FileBuildPart)
Write-Host "FortiClient détecté : $FctVersion"
if ($FctVersion -lt $MinVersion) {
    Stop-Script 11 "FortiClient $FctVersion < $MinVersion : SAML sur IPsec non supporté."
}

# --- 2. Fichier .reg cohérent ---
$RegPath = Join-Path $PSScriptRoot $RegFile
if (-not (Test-Path -LiteralPath $RegPath)) { Stop-Script 12 "Fichier introuvable : $RegPath" }

$RegContent = Get-Content -LiteralPath $RegPath -Raw   # gère l'UTF-16 des exports regedit
$Expected = "IPSec\Tunnels\$TunnelName]"
if ($RegContent.IndexOf($Expected, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
    Stop-Script 12 "Le .reg ne contient pas la clé '...\$Expected'. Fichier modèle non remplacé ou mauvais nom de tunnel ?"
}

# --- 3. Import dans la vue 64 bits ---
Write-Host "Import de $RegPath"
$out = & reg.exe import "$RegPath" /reg:64 2>&1
$rc = $LASTEXITCODE
$out | ForEach-Object { Write-Host "  reg.exe : $_" }
if ($rc -ne 0) { Stop-Script 13 "reg.exe import a renvoyé $rc" }

# --- 4. Nettoyage des anciens profils SSL VPN ---
foreach ($old in $OldSslTunnelKeys) {
    if (Test-Key64 $old) {
        Remove-Key64 $old
        Write-Host "Ancien profil supprimé : HKLM\$old"
    } else {
        Write-Host "Ancien profil absent (rien à faire) : HKLM\$old"
    }
}

# --- 5. Contrôle et marquage ---
$TunnelKey = "SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\$TunnelName"
if (-not (Test-Key64 $TunnelKey)) { Stop-Script 14 "Tunnel absent après import : HKLM\$TunnelKey" }

Set-Marker64
Stop-Script 0 "Tunnel '$TunnelName' déployé, marqueur HKLM\$MarkerKey = $ConfigVersion"
