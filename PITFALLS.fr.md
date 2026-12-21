# Points d'attention : déploiement du tunnel FortiClient VPN via Intune

[English](PITFALLS.md) · **Français**

Chaque point suit la même structure : **le risque**, **le symptôme** (ce qu'on observe), **comment l'éviter ou le vérifier**.
Points classés du plus probable au moins probable.

---

## 1. ⚠️ Le piège 32 bits / 64 bits

### Le risque
Un Windows 64 bits a **deux vues du registre** :

| Programme qui écrit | Où ça atterrit réellement | FortiClient (64 bits) le voit ? |
|---|---|---|
| 64 bits | `HKLM\SOFTWARE\Fortinet\...` | ✅ Oui |
| 32 bits | `HKLM\SOFTWARE\WOW6432Node\Fortinet\...` | ❌ Non |

La redirection est **silencieuse** : Windows ne signale ni erreur ni avertissement.

**L'agent Intune (IME) est un programme 32 bits.** Par défaut, il lance donc PowerShell en 32 bits.

### Le symptôme
- Le script se termine en succès et Intune affiche « Installé ».
- Le tunnel n'apparaît pas dans FortiClient.
- Le test « à la main » fonctionnait, parce que la console PowerShell ouverte normalement est en 64 bits.

### Ce qui protège ce paquet
1. Les 2 lignes `sysnative` au début des scripts : en 32 bits, le script se relance lui-même en 64 bits. Le chemin `C:\Windows\sysnative` n'existe que pour un programme 32 bits.
2. `reg import ... /reg:64` force la vue 64 bits pour l'import.
3. `OpenBaseKey(..., 'Registry64')` force la vue 64 bits pour les lectures et écritures dans les scripts.

### Comment vérifier
Teste en **SYSTEM** (le compte utilisé par Intune) et en **PowerShell 32 bits** (comme l'IME) :
```bat
psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Package\Install.ps1
```
> Les noms sont trompeurs : `SysWOW64` contient les programmes **32 bits** et `System32` contient les **64 bits**.

Puis dans regedit :
- ✅ le tunnel doit apparaître sous `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\`
- ❌ il ne doit **pas** apparaître sous `HKLM\SOFTWARE\WOW6432Node\Fortinet\...`

Pour savoir dans quel mode tourne une console : `[Environment]::Is64BitProcess` (`True` = 64 bits).

### Pourquoi tester aussi en SYSTEM
Le compte SYSTEM n'a ni ton profil, ni tes lecteurs réseau, ni tes variables d'environnement (son dossier temporaire est `C:\Windows\Temp`). Un script qui marche dans ta console admin peut échouer sous SYSTEM.

---

## 2. La PSK exportée ne fonctionne pas sur un autre poste

**Le risque** : dans le registre, la clé pré-partagée (PSK) est chiffrée. Selon un retour de la communauté Fortinet, ce chiffrement dépendrait du poste. D'autres admins disent que l'export fonctionne tel quel.
**Le symptôme** : sur un poste autre que le poste de référence, le tunnel apparaît dans FortiClient mais la connexion échoue (la phase IKE ne monte pas). Le log du FortiGate montre un échec d'authentification de la phase 1.
**Comment vérifier** : teste la connexion SAML sur **2 ou 3 postes différents** du poste de référence avant tout déploiement large. Si ça échoue, il faut une autre méthode (import XML avec la PSK en clair), à préparer à part.

---

## 3. Paramètres différents entre les 3 scripts

**Le risque** : `$TunnelName` et `$ConfigVersion` doivent avoir **la même valeur** dans `Install.ps1`, `Uninstall.ps1` et `Detect.ps1`.
**Le symptôme** : l'installation réussit, mais Intune affiche un échec du type « l'application n'a pas été détectée après une installation réussie » (en général le code `0x87D1041C`). Comme l'app reste « non détectée », Intune la réinstalle à chaque cycle.
**Comment l'éviter** : après chaque modification, relis les trois en-têtes côte à côte. Lance `Detect.ps1` sur le poste de test : il doit afficher une ligne de texte.

---

## 4. Le fichier .reg modifié ou réenregistré dans un autre encodage

**Le risque** : regedit exporte en **UTF-16** (en-tête `Windows Registry Editor Version 5.00`). Si tu ouvres le fichier dans un éditeur et le réenregistres en UTF-8, l'import peut échouer ou mal lire les valeurs.
**Le symptôme** : le script renvoie le code 13 (échec de `reg import`), ou le tunnel est créé avec des valeurs illisibles.
**Comment l'éviter** : ne modifie pas le `.reg`. Si tu dois le lire, utilise un éditeur qui conserve l'encodage d'origine, ou refais l'export depuis regedit.

---

## 5. Des données du compte de test dans l'export

**Le risque** : si le tunnel du poste de référence a servi avec ton compte de test, l'export peut contenir des valeurs propres à ce compte (nom d'utilisateur mémorisé, options « sauvegarder »).
**Le symptôme** : tous les utilisateurs voient le nom du compte de test pré-rempli.
**Comment l'éviter** : avant l'export, **décoche toute mémorisation d'identifiants** dans le profil. Après l'export, parcours le `.reg` et vérifie qu'il ne contient aucun nom d'utilisateur ni adresse e-mail.

---

## 6. Versions de FortiClient différentes sur le parc

**Le risque** : le format de la clé du tunnel peut changer d'une version de FortiClient à l'autre. Un export fait en 7.4.3 n'est pas forcément lu à l'identique par une 7.2.x.
**Le symptôme** : le tunnel est présent mais incomplet ou mal interprété sur certains postes seulement.
**Comment l'éviter** : relève les versions présentes sur le parc (inventaire Intune des apps découvertes). Fais l'export depuis la version majoritaire et teste un poste de chaque version. Pour rappel : SAML sur IPsec demande au moins la 7.2.4 (règle de configuration requise), et la dernière version gratuite est la 7.4.3.

---

## 7. Console FortiClient ouverte pendant l'import

**Le risque** : pas confirmé, mais certaines applications réécrivent leur configuration en mémoire quand on les ferme, ce qui écraserait l'import.
**Le symptôme** : le tunnel apparaît, puis disparaît ou revient à l'ancien état après fermeture ou réouverture de FortiClient.
**Comment vérifier** : sur le poste de test, lance l'installation **console ouverte**, puis ferme et rouvre FortiClient et vérifie que le tunnel est toujours là. Dans tous les cas, l'utilisateur devra peut-être rouvrir la console pour voir le nouveau tunnel.

---

## 8. Sécurité du poste : EDR, AppLocker, WDAC

**Le risque** :
- **PsExec** (utilisé pour le test en SYSTEM) est souvent détecté ou bloqué par les EDR, Sophos compris, parce que les attaquants l'utilisent aussi.
- Sur un poste durci (AppLocker ou WDAC), PowerShell peut passer en **mode de langage restreint**. Les appels .NET des scripts (`[Microsoft.Win32.RegistryKey]::OpenBaseKey`) risquent alors d'être bloqués.
- Un EDR peut aussi signaler un script PowerShell qui modifie le registre en SYSTEM.

**Le symptôme** : PsExec bloqué ou mis en quarantaine, échec du script avec une erreur de langage restreint, ou alerte côté EDR.
**Comment l'éviter** : préviens l'équipe sécurité ou le SOC avant le test. Prévois si besoin une exclusion temporaire pour PsExec sur le poste de test. Vérifie avec le client si AppLocker ou WDAC est actif.

---

## 9. Délai d'application par Intune

**Le risque** : l'agent Intune vérifie les nouvelles apps Win32 environ **toutes les heures**, ou au redémarrage du service ou du poste. Le poste doit être allumé et connecté.
**Le symptôme** : « rien ne se passe » juste après l'affectation.
**Comment l'éviter** : prévois un délai, ce n'est pas une panne. Pour accélérer sur un poste pilote, redémarre-le ou redémarre le service `IntuneManagementExtension`. Le bouton « Synchroniser » ne relance pas toujours l'IME.

---

## 10. Affectation « Désinstaller » faite par erreur

**Le risque** : `Uninstall.ps1` supprime le tunnel. Une affectation « Désinstaller » sur le mauvais groupe **coupe l'accès VPN** des utilisateurs concernés.
**Le symptôme** : le tunnel disparaît de FortiClient sur tout un groupe de postes.
**Comment l'éviter** : affecte uniquement à des **groupes d'appareils** dédiés (pilote, puis production). Utilise « Désinstaller » seulement pour un retour arrière volontaire.

---

## 11. Changement côté FortiGate (PSK, adresse, ports)

**Le risque** : la config déployée est une photo du tunnel au moment de l'export. Si la PSK, l'adresse de la passerelle ou les paramètres IKE changent sur le FortiGate, les postes ne suivent pas.
**Le symptôme** : connexions en échec sur tout le parc après une modification du FortiGate.
**Comment l'éviter** : pour tout changement côté FortiGate, refais l'export, passe à `ConfigVersion` 1.1 et publie une nouvelle version de l'app (procédure « Changer la config plus tard » du README).

---

## 12. Chemin de l'ancien profil SSL non vérifié

**Le risque** : le chemin `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\` utilisé pour supprimer l'ancien profil n'a pas été vérifié sur ta version de FortiClient.
**Le symptôme** : l'ancien profil SSL reste visible dans FortiClient. C'est sans danger : si le chemin est faux, le script ne supprime rien.
**Comment vérifier** : dans regedit sur le poste de référence, repère où se trouve réellement le profil SSL et corrige le chemin dans `Install.ps1` si besoin.
