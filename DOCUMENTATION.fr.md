# FortiClient VPN gratuit : pousser le tunnel IPsec avec Intune (sans EMS)

[English](DOCUMENTATION.md) · **Français**

```
FortiClientVPN-Intune/
├── Package/             <- ce dossier devient le .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg    <- MODÈLE : à remplacer par ton export
├── Detect.ps1           <- chargé à part dans Intune (règle de détection)
└── PITFALLS.fr.md       <- à lire avant le test : pièges connus et vérifications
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

1. **Export** : sur le poste de référence, dans regedit, clic droit sur `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<NomDuTunnel>` > Exporter. Le fichier remplace `Package\FCT-IPsec.reg`.
2. **Test local** en SYSTEM et en 32 bits, comme l'agent Intune (PsExec de Sysinternals) :
   ```bat
   psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Package\Install.ps1
   ```
   Lis le log `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log`, puis vérifie la connexion SAML **sur 2 ou 3 postes autres que le poste de référence**. C'est ce test qui dit si la PSK exportée fonctionne ailleurs.
3. **Paquet** : `IntuneWinAppUtil.exe -c .\Package -s Install.ps1 -o .\out -q`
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

---

## Liens de référence (documentation officielle Microsoft et Fortinet)

Classés dans l'ordre du projet. Pour chaque lien, la raison de sa présence et ce qu'il permet de vérifier dans ce paquet.

### 1. Comprendre ce qu'on déploie (côté Fortinet)

- **[FortiClient : client VPN autonome (version gratuite)](https://docs.fortinet.com/document/forticlient/7.2.6/administration-guide/269779)**
  Pourquoi : la doc officielle de la version gratuite. Elle confirme qu'il n'y a **pas de gestion centralisée**, d'où la nécessité de passer par Intune et le registre, et que la version gratuite **gère SAML**.

- **[Technical Tip : FortiClient licensing and support](https://community.fortinet.com/forticlient-4/technical-tip-forticlient-licensing-and-support-98055)**
  Pourquoi : la différence entre la version gratuite et la version sous licence EMS. On y lit que **les versions 7.4.4 et 7.4.5 n'ont pas d'agent VPN gratuit** et qu'il faut rester en **7.4.3** : à vérifier avant de choisir la version installée sur le parc.

- **[Technical Tip : Deploy the FortiClient VPN configuration in unmanaged endpoints](https://community.fortinet.com/forticlient-4/technical-tip-deploy-the-forticlient-vpn-configuration-in-unmanaged-endpoints-190744)**
  Pourquoi : **c'est la méthode utilisée par ce paquet**. Fortinet y décrit l'export de la clé `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels` sur un poste, puis son import sur les autres. Ce paquet ne fait qu'automatiser ces étapes avec Intune.

### 2. La configuration VPN côté FortiGate (pour vérifier le tunnel)

- **[SAML-based authentication for FortiClient remote access dialup IPsec VPN clients](https://docs.fortinet.com/document/fortigate/latest/administration-guide/951346/saml-based-authentication-for-forticlient-remote-access-dialup-ipsec-vpn-clients)**
  Pourquoi : la doc de référence de l'IPsec avec SAML. Elle donne le prérequis qui justifie la règle Intune « FortiClient ≥ 7.2.4 » : **SAML sur IPsec n'est supporté qu'à partir de FortiClient 7.2.4, et uniquement en IKEv2**.

- **[Technical Tip : How to configure Microsoft Entra ID SAML with dial-up IPsec VPN](https://community.fortinet.com/t5/FortiGate/Technical-Tip-How-to-configure-Microsoft-Entra-ID-SAML/ta-p/307457)**
  Pourquoi : l'exemple pas à pas avec **Entra ID** (application d'entreprise, `ike-saml-server`, groupe, phase 1). À comparer avec la config du FortiGate si la connexion échoue après le déploiement.

- **[SSL VPN tunnel mode to IPsec VPN migration (FortiOS 7.6)](https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/155142)**
  Pourquoi : explique pourquoi on quitte le SSL VPN (mode tunnel remplacé par IPsec en 7.6.3) et renvoie au guide de migration complet, y compris la partie postes clients.

- **[Technical Tip : Recommended basic configuration for SSL VPN to IPsec VPN migration with SAML authentication](https://community.fortinet.com/fortigate-3/technical-tip-recommended-basic-configuration-for-ssl-vpn-to-ipsec-vpn-migration-with-saml-authentication-205467)**
  Pourquoi : la configuration de base recommandée par Fortinet pour une migration SSL vers IPsec avec SAML. Utile pour vérifier que la config du FortiGate suit les recommandations.

### 3. Comprendre Intune et les apps Win32 (pour un novice)

- **[Win32 app management in Microsoft Intune](https://learn.microsoft.com/intune/app-management/deployment/win32)**
  Pourquoi : la présentation des « apps Win32 », le type d'app utilisé ici. Elle explique ce que c'est et quels sont les prérequis (postes joints à Entra ID et inscrits dans Intune).

- **[Support Tip : flow behind deployment, delivery and processing of a Win32 app](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/develop-deliver-working-win32-app-via-intune)**
  Pourquoi : **le meilleur point de départ pour un novice**. Un schéma montre le chemin complet, de la console Intune jusqu'à l'exécution du script sur le poste. Microsoft y conseille aussi de **tester l'installation à la main avant de passer par Intune** (étape 2 de ce README).

- **[Intune Management Extension (IME)](https://learn.microsoft.com/intune/device-management/tools/management-extension-windows)**
  Pourquoi : l'IME est l'agent qui exécute `Install.ps1` et `Detect.ps1` sur le poste. Cette page explique quand il s'installe, sous quel nom de service il apparaît et comment il se synchronise.

### 4. Créer et configurer l'app Win32 (étapes 3 et 4 du README)

- **[Prepare Win32 app content for upload](https://learn.microsoft.com/mem/intune/apps/apps-win32-prepare)** et **[Microsoft Win32 Content Prep Tool (GitHub Microsoft)](https://github.com/Microsoft/Microsoft-Win32-Content-Prep-Tool)**
  Pourquoi : comment transformer le dossier `Package\` en fichier `.intunewin` avec `IntuneWinAppUtil.exe`, et la signification des options `-c`, `-s`, `-o` et `-q`.

- **[Add, assign and monitor a Win32 app](https://learn.microsoft.com/mem/intune/apps/apps-win32-add)**
  Pourquoi : **la page principale pour vérifier chaque champ** de l'étape 4 : commandes d'installation et de désinstallation, comportement « Système », codes de retour. Deux sections en particulier :
  - [Configuration requise](https://learn.microsoft.com/mem/intune/apps/apps-win32-add#step-3-requirements) : la règle « FortiClient.exe ≥ 7.2.4 ».
  - [Règles de détection](https://learn.microsoft.com/mem/intune/apps/apps-win32-add#step-4-detection-rules) : pourquoi `Detect.ps1` doit **renvoyer le code 0 et écrire du texte** pour qu'Intune considère l'app comme installée.

- **[Assign apps to groups](https://learn.microsoft.com/mem/intune/apps/apps-deploy)**
  Pourquoi : la différence entre **Obligatoire**, **Disponible** et **Désinstaller**, et ce qui se passe quand un appareil reçoit plusieurs affectations contradictoires. Utile pour comprendre pourquoi on affecte en Obligatoire à un groupe d'appareils, et quand `Uninstall.ps1` s'exécute.

- **[Add Win32 app supersedence](https://learn.microsoft.com/mem/intune/apps/apps-win32-supersedence)**
  Pourquoi : la procédure « Changer la config plus tard ». Elle explique comment une nouvelle version remplace l'ancienne, et ce que fait l'option « Désinstaller la version précédente ».

### 5. Vérifier et dépanner sur le poste

- **[Troubleshoot Win32 app issues](https://learn.microsoft.com/mem/intune/apps/apps-win32-troubleshoot)**
  Pourquoi : où se trouvent les journaux de l'IME (`C:\ProgramData\Microsoft\IntuneManagementExtension\Logs`, le même dossier que le log de ce script) et comment les lire avec CMTrace.

- **[Troubleshooting Win32 app installations with Intune](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/troubleshoot-win32-app-install)**
  Pourquoi : la méthode pour analyser une installation en échec à partir des fichiers de diagnostic, avec le bouton « Collecter les diagnostics » sur l'app.

- **[Collect diagnostics from an Intune managed device](https://learn.microsoft.com/mem/intune/remote-actions/collect-diagnostics)**
  Pourquoi : pour récupérer les journaux d'un poste **à distance, sans déranger l'utilisateur**. Le log `FortiClientVPN-Config.log` est dans le dossier collecté.

- **[PsExec (Sysinternals)](https://learn.microsoft.com/sysinternals/downloads/psexec)**
  Pourquoi : l'outil Microsoft utilisé à l'étape 2 pour lancer le script **en compte SYSTEM**, comme le fait Intune. On reproduit ainsi les conditions réelles avant le déploiement.

### 6. Comprendre ce que fait le script (lignes techniques)

- **[File System Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/file-system-redirector)**
  Pourquoi : explique le chemin `sysnative` des 2 lignes de relance en 64 bits. Ce chemin n'est visible que par un programme 32 bits (comme l'agent Intune) et lui donne accès au vrai PowerShell 64 bits.

- **[Registry Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/registry-redirector)**
  Pourquoi : explique **pourquoi un script en 32 bits écrirait dans `WOW6432Node`**, là où FortiClient ne lit pas sa config. C'est la raison de la relance en 64 bits, de `/reg:64` et de `Registry64` dans les scripts.

- **[reg import](https://learn.microsoft.com/windows-server/administration/windows-commands/reg-import)**
  Pourquoi : la commande qui importe le `.reg`. On y vérifie le sens de l'option `/reg:64` (vue 64 bits du registre) et les codes de retour (0 = succès, 1 = échec), testés par le script (code 13).

- **[RegistryKey.OpenBaseKey (.NET)](https://learn.microsoft.com/dotnet/api/microsoft.win32.registrykey.openbasekey)**
  Pourquoi : la fonction utilisée dans les trois scripts pour lire et écrire le registre **en vue 64 bits forcée**, quel que soit le mode d'exécution de PowerShell. C'est une seconde sécurité en plus de la relance en 64 bits.
