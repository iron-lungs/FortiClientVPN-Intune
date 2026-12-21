# FortiClient VPN gratuit : pousser le tunnel IPsec avec Intune (sans EMS)

```
FortiClientVPN-Intune/
├── Paquet/              <- ce dossier devient le .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg    <- MODÈLE : à remplacer par ton export
└── Detect.ps1           <- chargé à part dans Intune (règle de détection)
```

## Ce que le script modifie, et rien d'autre

| Clé (HKLM, vue 64 bits) | Action |
|---|---|
| `SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<TunnelName>` | Import du .reg |
| `SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<OldSslName>` | Suppression, seulement si `$OldSslName` est renseigné |
| `SOFTWARE\FortiClientVPN-Intune` | Marqueur créé par le script, lu par la détection |

Garde-fous :
- refus si le nom de tunnel est vide ou contient `\` ;
- refus si le .reg contient une autre clé que celle du tunnel, ou une ligne de suppression.

Dans les deux cas, le script s'arrête avant d'avoir rien modifié.

## Les 3 valeurs à renseigner

| Variable | Fichiers | Où la trouver |
|---|---|---|
| `$TunnelName` | Install, Uninstall, Detect | Nom du tunnel IPsec dans la liste déroulante de FortiClient, identique au nom de la sous-clé dans regedit |
| `$OldSslName` | Install | Nom de l'ancien profil SSL VPN dans FortiClient. Vérifie dans regedit qu'il se trouve bien sous `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\`. S'il est ailleurs, corrige ce chemin dans Install.ps1. Laisse `''` pour ne rien supprimer. |
| `$ConfigVersion` | Install, Detect | `1.0` au départ, à changer à chaque nouvelle config |

## Étapes

1. **Export** : sur le poste de référence, dans regedit, clic droit sur `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<NomDuTunnel>` > Exporter. Le fichier remplace `Paquet\FCT-IPsec.reg`.
2. **Test local** en SYSTEM et en 32 bits, comme l'agent Intune (PsExec de Sysinternals) :
   ```bat
   psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Paquet\Install.ps1
   ```
   Lis le log `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log`, puis vérifie la connexion SAML **sur 2 ou 3 postes autres que le poste de référence**. C'est ce test qui dit si la PSK exportée fonctionne ailleurs.
3. **Paquet** : `IntuneWinAppUtil.exe -c .\Paquet -s Install.ps1 -o .\out -q`
4. **App Win32 dans Intune**
   - Installation : `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Install.ps1`
   - Désinstallation : `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Uninstall.ps1`
   - Comportement d'installation : **Système**
   - Configuration requise > règle Fichier : `C:\Program Files\Fortinet\FortiClient`, `FortiClient.exe`, Version **≥ 7.2.4**, 32 bits : **Non**
   - Détection : **script personnalisé** `Detect.ps1`, exécution en 32 bits : **Non**
   - Affectation : groupe **d'appareils** pilote, en **Obligatoire**

## Codes de sortie

| Code | Signification |
|---|---|
| 0 | OK |
| 10 | FortiClient absent |
| 12 | Paramètre ou .reg refusé par les garde-fous (rien n'a été modifié) |
| 13 | `reg import` en échec |
| 14 | Tunnel absent après import |

## Changer la config plus tard

Nouvel export, `$ConfigVersion` à `1.1` dans Install.ps1 **et** Detect.ps1, nouveau .intunewin, nouvelle app qui **remplace** l'ancienne (supersedence) sans cocher « Désinstaller la version précédente ».
