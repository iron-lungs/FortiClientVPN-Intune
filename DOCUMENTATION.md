# FortiClient VPN gratuit : déployer la config IPsec SAML avec Intune (sans EMS)

Ce paquet pousse **la configuration du tunnel** sur des postes Windows où FortiClient VPN gratuit est déjà installé. Il n'installe pas FortiClient.

```
FortiClientVPN-Intune/
├── README.md
├── Methode-A-Registre/      <- à essayer en premier
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg        <- MODÈLE : à remplacer par ton export
├── Methode-B-FCConfig/      <- plan B si la PSK ne passe pas
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── (FCT-IPsec.conf)     <- à ajouter : ton export FCConfig
└── Detection/
    └── Detect.ps1           <- à charger dans Intune (pas dans le .intunewin)
```

---

## 1. Paramètres à aligner dans tous les scripts

| Paramètre | Où | Rôle |
|---|---|---|
| `$TunnelName` | Install, Uninstall, Detect | Nom exact du tunnel (sous-clé de `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels`) |
| `$MarkerKey` | Install, Uninstall, Detect | Clé de marquage, ex. `SOFTWARE\<NomClient>\FortiClientVPN` |
| `$ConfigVersion` / `$ExpectedVersion` | Install / Detect | Version de la config, la même dans les deux |
| `$OldSslTunnelKeys` | Install | Anciens profils SSL VPN à supprimer (chemin exact relevé dans regedit) |
| `$ConfPassword` | Install (méthode B) | Mot de passe de l'export FCConfig |

---

## 2. Préparer la config sur le poste de référence

Sur le poste où le tunnel IPsec + SAML Entra ID fonctionne avec ton compte de test.

**Méthode A (registre)**
1. `regedit` > `HKEY_LOCAL_MACHINE\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<NomDuTunnel>`
2. Clic droit > **Exporter** > remplace `Methode-A-Registre\FCT-IPsec.reg`.
3. Repère au passage la clé de l'ancien profil SSL VPN pour `$OldSslTunnelKeys`.

**Méthode B (FCConfig)**, dans une invite de commandes administrateur, console FortiClient fermée :
```bat
cd "C:\Program Files\Fortinet\FortiClient"
FCConfig.exe -m vpn -f C:\Temp\FCT-IPsec.conf -o export -i 1 -p <MotDePasse>
```
Copie le fichier dans `Methode-B-FCConfig\` et renseigne `$ConfPassword`.
Si le fichier est un XML lisible et que la PSK chiffrée (`Enc...`) ne passe pas sur un autre poste, remplace-la par la PSK en clair dans `<preshared_key>` : l'import FortiClient accepte les deux formats.

> ⚠️ La méthode B peut **remplacer toutes les connexions VPN** existantes du client. C'est souvent ce que tu veux (ça fait disparaître le profil SSL), mais il faut le savoir.

---

## 3. Tester en local AVANT Intune

Tester en **SYSTEM** et en **PowerShell 32 bits** pour reproduire les conditions de l'IME (avec PsExec de Sysinternals) :

```bat
psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Methode-A-Registre\Install.ps1
echo %ERRORLEVEL%
```

Puis vérifier :
- le log `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log`
- que le tunnel est sous `HKLM\SOFTWARE\Fortinet\...` et **pas** sous `WOW6432Node`
- `Detection\Detect.ps1` renvoie une ligne et le code 0
- **la connexion SAML fonctionne sur 2 ou 3 postes différents du poste de référence** (c'est là que se joue la portabilité de la PSK)
- méthode B : avec le VPN connecté, l'install doit renvoyer 1618. Si elle renvoie 1618 alors que le VPN est déconnecté, passe `$DeferIfVpnUp = $false`.

---

## 4. Créer le paquet .intunewin

Avec le [Microsoft Win32 Content Prep Tool](https://github.com/Microsoft/Microsoft-Win32-Content-Prep-Tool) :

```bat
IntuneWinAppUtil.exe -c .\Methode-A-Registre -s Install.ps1 -o .\out -q
```
(remplace par `.\Methode-B-FCConfig` pour la méthode B)

---

## 5. Créer l'app Win32 dans Intune

**Applications > Windows > Ajouter > Application Windows (Win32)**, puis le fichier `.intunewin`.

**Programme**
| Champ | Valeur |
|---|---|
| Commande d'installation | `powershell.exe -ExecutionPolicy Bypass -NoProfile -NonInteractive -File .\Install.ps1` |
| Commande de désinstallation | `powershell.exe -ExecutionPolicy Bypass -NoProfile -NonInteractive -File .\Uninstall.ps1` |
| Comportement d'installation | **Système** |
| Comportement de redémarrage | Aucune action spécifique |
| Codes de retour | Garder ceux par défaut (0 = Réussite, 1618 = Nouvelle tentative) |

Les scripts se relancent seuls en 64 bits via `sysnative`. Pas besoin de mettre ce chemin dans la commande.

**Configuration requise**
- Système : Windows 10/11 x64
- Règle supplémentaire (Fichier) :
  - Chemin : `C:\Program Files\Fortinet\FortiClient`
  - Fichier : `FortiClient.exe`
  - Méthode : **Version**, opérateur **Supérieur ou égal à**, valeur `7.2.4`
  - Associé à une application 32 bits sur des clients 64 bits : **Non**

  Les postes sans FortiClient ou avec une version trop ancienne apparaîtront en « Non applicable », pas en échec.

**Règles de détection** : *Utiliser un script de détection personnalisé*
- Script : `Detection\Detect.ps1`
- Exécuter le script en tant que processus 32 bits sur des clients 64 bits : **Non**
- Appliquer la vérification de signature : **Non**

Alternative sans script : une règle de type **Registre** sur `HKEY_LOCAL_MACHINE\SOFTWARE\<NomClient>\FortiClientVPN`, valeur `ConfigVersion`, comparaison de chaînes, égal à `1.0`, 32 bits **Non**. Le script personnalisé vérifie en plus que le tunnel existe toujours : si un utilisateur le supprime, l'app « Obligatoire » est redétectée comme absente et Intune la réapplique.

**Affectations** : groupe d'**appareils**, en **Obligatoire**. Commence par un groupe pilote.

---

## 6. Modifier la config plus tard

1. Mets à jour le `.reg` ou le `.conf`.
2. Passe `$ConfigVersion` (Install.ps1) et `$ExpectedVersion` (Detect.ps1) à `1.1`.
3. Recrée le `.intunewin`, crée une **nouvelle** app Win32 et, dans **Remplacement** (supersedence), remplace l'ancienne **sans** cocher « Désinstaller l'app précédente ». Sinon l'Uninstall.ps1 de l'ancienne version supprime le tunnel juste avant la réinstallation, ce qui n'est pas grave mais ne sert à rien.

---

## 7. Codes de sortie

| Code | Signification |
|---|---|
| 0 | Succès |
| 10 | FortiClient introuvable |
| 11 | FortiClient < 7.2.4 (SAML sur IPsec non supporté) |
| 12 | Fichier .reg/.conf absent, modèle non remplacé, ou mot de passe non renseigné |
| 13 | `reg.exe import` en échec (méthode A) |
| 14 | Tunnel absent du registre après import |
| 15 | `FCConfig.exe` introuvable (méthode B) |
| 1618 | VPN connecté, import reporté (Intune réessaie) |

Logs côté poste :
- `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log` (ce script)
- `IntuneManagementExtension.log` et `AppWorkload.log` dans le même dossier (côté IME)

---

## 8. Points de vigilance

- **Pas de support Fortinet** sur le client gratuit : en cas de bug côté client, tu es seul.
- **Version** : pas d'agent gratuit en 7.4.4 ni en 7.4.5. La dernière version gratuite est la 7.4.3.
- **Secrets dans le paquet** : la PSK (en clair si tu l'as modifiée) et le mot de passe FCConfig sont dans le `.intunewin`. Le contenu est extrait dans `C:\Windows\IMECache` (accès restreint) puis nettoyé après l'installation. Limite quand même l'accès admin Intune à cette app, et n'utilise pas ce mot de passe ailleurs.
- **Ce qu'on peut pousser** : la définition du tunnel. Les fonctions de gestion centralisée (verrouillage de l'interface, politiques avancées) sont réservées à EMS.
