# Changelog

[English](CHANGELOG.md) · **Français**

Chaque version est publiée telle qu'elle est sortie de l'itération de travail correspondante. Les remarques de la rubrique **Analyse** sont des observations : elles ne modifient pas le code de la version concernée.

Les noms de fichiers et de dossiers des entrées v1 à v4 sont ceux de l'époque (`Paquet/`, `POINTS-ATTENTION.md`, `Methode-A-Registre/`…) : ils ont été renommés en v5.

---

## v5 : version anglaise, repo bilingue

La logique des scripts est strictement identique à la v4 : seuls les commentaires et les textes des messages sont traduits.

### Renommé
- `Paquet/` → `Package/`.
- `POINTS-ATTENTION.md` → `PITFALLS.fr.md` (français), avec sa version anglaise `PITFALLS.md`.
- `README.md`, `CHANGELOG.md`, `DOCUMENTATION.md` : les versions françaises deviennent `README.fr.md`, `CHANGELOG.fr.md` et `DOCUMENTATION.fr.md`. Les fichiers sans suffixe sont désormais en anglais.

### Ajouté
- Documentation anglaise : `README.md`, `CHANGELOG.md`, `DOCUMENTATION.md`, `PITFALLS.md`. Ce sont des traductions fidèles des fichiers français : mêmes sections, mêmes liens, aucune modification de fond.
- Un sélecteur de langue en tête de chaque document.
- Dans le README, une section « Langues » avec la règle de maintenance des paires de documents.

### Modifié
- `Package/Install.ps1` et `Package/Uninstall.ps1` : commentaires et messages de log traduits en anglais, ligne à ligne. Le code ne change pas : mêmes lignes, mêmes variables, mêmes codes de sortie.
- `Package/FCT-IPsec.reg` : commentaire du modèle traduit (`<NomDuTunnel>` devient `<TunnelName>`).
- `Detect.ps1` : inchangé, il était déjà en anglais.
- Documents français : chemins et liens mis à jour (`Package/`, `*.fr.md`) et sélecteur de langue ajouté. Le contenu est inchangé par ailleurs, en dehors du commit de relecture `c0025d0` (titre du piège 1 raccourci).

### Analyse
- ✅ Pas besoin de redéployer un paquet v4 déjà en place : le paquet se comporte exactement comme en v4, et `$ConfigVersion` ne change pas.
- ⚠️ Le log `FortiClientVPN-Config.log` contient désormais des messages en anglais (`Tunnel '…' in place`, `reg import failed`…). Si une recherche ou une règle de supervision s'appuie sur les messages français, il faut l'adapter, ou mieux, s'appuyer sur les codes de sortie, qui ne changent pas.
- ℹ️ Règle de maintenance : chaque document existe en paire, `X.md` (anglais) et `X.fr.md` (français). Toute modification se fait dans les deux fichiers, dans le même commit. Les scripts n'existent qu'une fois.
- ℹ️ La traduction est fidèle : les défauts connus de la documentation (PITFALLS §3, renvois au « README » dans DOCUMENTATION) sont conservés tels quels dans les deux langues.

---

## v4 : version finale, points d'attention

Version documentaire : les scripts (`Paquet/` et `Detect.ps1`) sont strictement identiques aux versions v2 et v3.

### Ajouté
- **`POINTS-ATTENTION.md`** : 12 pièges connus, classés du plus probable au moins probable. Chacun est présenté en trois temps : **le risque**, **le symptôme** observé et **comment l'éviter ou le vérifier**.
  1. Le piège 32 bits / 64 bits : redirection silencieuse vers `WOW6432Node`, ce qui protège le paquet, test PsExec en SYSTEM et en 32 bits.
  2. La PSK exportée qui ne fonctionne pas sur un autre poste.
  3. Des paramètres différents entre les scripts, qui provoquent l'erreur Intune `0x87D1041C` et une réinstallation en boucle.
  4. Le `.reg` réenregistré dans un autre encodage que l'UTF-16 de regedit.
  5. Des données du compte de test présentes dans l'export.
  6. Des versions de FortiClient différentes sur le parc.
  7. La console FortiClient ouverte pendant l'import.
  8. Les protections du poste : EDR, AppLocker, WDAC (mode de langage restreint, PsExec bloqué).
  9. Le délai d'application par Intune (environ une heure).
  10. Une affectation « Désinstaller » faite par erreur, qui coupe le VPN.
  11. Un changement côté FortiGate (PSK, adresse, IKE), qui impose un nouvel export et une nouvelle `ConfigVersion`.
  12. Le chemin de l'ancien profil SSL, non vérifié.

### Modifié
- `DOCUMENTATION.md` : l'arborescence ajoute `POINTS-ATTENTION.md` (« à lire avant le test »). Le reste du contenu est inchangé.

### Analyse
- ✅ **Couvre la plupart des risques relevés en v2** : l'absence de plan B pour la PSK (§2), la version de FortiClient assurée par la seule règle Intune (§6, sous forme de rappel), et le chemin SSL (§12).
- ⚠️ **§3, petite incohérence** : le texte dit que `$TunnelName` **et** `$ConfigVersion` doivent avoir la même valeur dans `Install.ps1`, `Uninstall.ps1` et `Detect.ps1`. Or `Uninstall.ps1` ne contient que `$TunnelName`. La règle exacte, déjà juste dans `DOCUMENTATION.md`, est la suivante : `$TunnelName` dans les 3 scripts, `$ConfigVersion` dans Install et Detect.
- ℹ️ **§1** : la relance en 64 bits par `sysnative` n'existe que dans `Install.ps1` et `Uninstall.ps1`. Pour `Detect.ps1`, la protection vient de `Registry64` et du réglage Intune « exécuter en 32 bits : Non ».
- ℹ️ **§2** : la « méthode d'import XML avec la PSK en clair » à préparer en cas d'échec correspond à la méthode B (FCConfig) de la v1. Elle reste consultable dans l'historique (tag `v1`, dossier `Methode-B-FCConfig/`).
- ℹ️ Un avertissement de la v1 n'est pas revenu : **les secrets contenus dans le `.intunewin`**, c'est-à-dire la PSK de l'export, qui imposent de limiter les droits d'administration Intune sur cette app. Le README du repo le rappelle pour git, pas pour Intune.
- ℹ️ L'ordre « suppression du profil SSL avant le contrôle du tunnel », relevé en v2, n'est pas mentionné. Le risque reste faible.

### Bilan v1 → v4
Le paquet final est **plus simple** (une méthode, 3 paramètres, scripts 2 à 3 fois plus courts), **plus sûr** (garde-fous avant toute modification) et **mieux documenté** (étapes, liens officiels, pièges connus). En contrepartie, il **abandonne la méthode FCConfig** : si la PSK exportée ne fonctionne pas sur d'autres postes, la v1 reste la base à reprendre.

---

## v3 : liens de référence dans la documentation

Version purement documentaire : les scripts (`Paquet/` et `Detect.ps1`) sont strictement identiques à la v2.

### Ajouté
- Dans `DOCUMENTATION.md`, une section **« Liens de référence (documentation officielle Microsoft et Fortinet) »** : 25 liens classés dans l'ordre du projet, chacun avec la raison de sa présence et ce qu'il permet de vérifier dans le paquet.
  1. **Comprendre ce qu'on déploie (Fortinet)** : FortiClient VPN gratuit, licences gratuites et EMS, méthode officielle de déploiement sur des postes non gérés, celle que ce paquet automatise.
  2. **Configuration côté FortiGate** : SAML sur IPsec dialup, qui justifie le prérequis FortiClient ≥ 7.2.4 en IKEv2, exemple pas à pas avec Entra ID, migration SSL VPN → IPsec (FortiOS 7.6) et configuration de base recommandée.
  3. **Intune et les apps Win32, pour un novice** : présentation, parcours complet d'une app Win32, Intune Management Extension.
  4. **Créer et configurer l'app Win32** : préparation du `.intunewin`, ajout de l'app (configuration requise, règles de détection), affectations, remplacement (supersedence).
  5. **Vérifier et dépanner** : journaux de l'IME, analyse d'un échec, collecte de diagnostics à distance, PsExec.
  6. **Lignes techniques du script** : redirections WOW64 du système de fichiers et du registre, `reg import`, `RegistryKey.OpenBaseKey`.

### Modifié
- Rien dans le code. Le contenu existant de la documentation (v2) est conservé à l'identique, la section est ajoutée à la fin.

### Analyse
- ✅ **Les 25 liens répondent (HTTP 200), contrôle du 21/12/2026.** Plusieurs sont redirigés, mais tous arrivent sur la bonne page :
  - les pages Intune en `learn.microsoft.com/mem/intune/apps/...` ont été déplacées vers `.../intune/app-management/deployment/...`. Les ancres `#step-3-requirements` et `#step-4-detection-rules` existent toujours sur la nouvelle page ;
  - côté Fortinet Community, trois articles ont changé d'adresse : licences, configuration de base de la migration, et SAML Entra ID, qui passe de l'ancienne URL `t5/.../ta-p/307457` au nouvel article 164015.
- ✅ La page Fortinet sur les licences confirme toujours que **7.4.3 est la dernière version gratuite** (pas d'agent VPN gratuit en 7.4.4) et que **SAML sur IKEv2** est pris en charge par l'agent gratuit.
- ℹ️ Nouveauté sur cette même page : **FortiClient Standalone v7.4.7** (mai 2026), une version **payante** qui fonctionne **sans EMS**. C'est une piste à garder en tête si le client gratuit, bloqué en 7.4.3, devient un problème.
- ℹ️ Les liens réintroduisent indirectement deux avertissements retirés en v2 (versions gratuites, absence de gestion centralisée), mais pas celui sur les secrets présents dans le `.intunewin`.
- ℹ️ La documentation renvoie à « l'étape 2 de ce README » ou aux « étapes 3 et 4 du README » : dans ce repo, ce README est `DOCUMENTATION.md`.

---

## v2 : réécriture en un seul paquet, avec garde-fous

Simplification complète : une seule méthode (import registre), des scripts beaucoup plus courts, et des garde-fous qui bloquent tout avant la moindre modification si un paramètre ou le `.reg` est suspect.

### Structure
| v1 | v2 |
|---|---|
| `Methode-A-Registre/Install.ps1` (136 lignes) | `Paquet/Install.ps1` (45 lignes) |
| `Methode-A-Registre/Uninstall.ps1` (40 lignes) | `Paquet/Uninstall.ps1` (13 lignes) |
| `Methode-A-Registre/FCT-IPsec.reg` | `Paquet/FCT-IPsec.reg` |
| `Detection/Detect.ps1` (28 lignes) | `Detect.ps1` (14 lignes) |
| `Methode-B-FCConfig/` | **supprimé** |
| `DOCUMENTATION.md` (152 lignes) | `DOCUMENTATION.md` (63 lignes, réécrit) |

### Ajouté
- **Garde-fou sur les noms** : `$TunnelName` vide ou contenant `\` → arrêt (code 12) dans `Install.ps1` **et** `Uninstall.ps1`. Même contrôle du `\` sur `$OldSslName`.
- **Garde-fou sur le `.reg`** : toutes les clés `[...]` du fichier doivent être la clé du tunnel ou ses sous-clés. Une autre clé ou une ligne de suppression `[-HKEY_...]` → arrêt (code 12) avant l'import.
- En-tête de `Install.ps1` qui liste les **seules** clés touchées par le script, repris dans la doc (« Ce que le script modifie, et rien d'autre »).

### Modifié
- **Ancien profil SSL** : `$OldSslTunnelKeys` (liste de chemins complets) est remplacé par `$OldSslName`, un simple nom. Le chemin `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<nom>` est désormais écrit dans le script.
- **Marqueur** : `HKLM\SOFTWARE\CLIENT\FortiClientVPN` (paramètre `$MarkerKey`) devient la clé fixe `HKLM\SOFTWARE\FortiClientVPN-Intune`. Il ne contient plus que `ConfigVersion` : `Method`, `TunnelName` et `InstalledUtc` sont retirés.
- **Paramètres** : il ne reste que 3 valeurs, `$TunnelName`, `$OldSslName` et `$ConfigVersion`. Dans `Detect.ps1`, `$ExpectedVersion` est renommé `$ConfigVersion`.
- **Relance en 64 bits** : la relance se fait maintenant si `C:\Windows\sysnative\...\powershell.exe` existe (ce chemin n'est visible que d'un processus 32 bits). Les variables `PROCESSOR_ARCHITEW6432` et `FCT_RELAUNCHED` ne servent plus.
- **Documentation** réécrite en 4 étapes : export, test local, paquet, app Win32. Commandes d'installation et de désinstallation sans `-NonInteractive`.
- **Modèle `.reg`** : commentaire raccourci, qui précise que l'installation s'arrête en code 12 tant que le modèle n'est pas remplacé.

### Supprimé
- **Méthode B (FCConfig)** en entier : `$ConfPassword`, fermeture de la console FortiClient, report de l'import si le VPN est connecté.
- **Contrôle de version de FortiClient dans le script** : seule la règle « Configuration requise » d'Intune (FortiClient.exe ≥ 7.2.4) l'assure désormais.
- **Codes de sortie** 11 (version trop ancienne), 15 (FCConfig introuvable) et 1618 (VPN connecté).
- **Log de la désinstallation** : `Uninstall.ps1` n'écrit plus dans `FortiClientVPN-Config.log`.
- **Dans la doc** : la section « Points de vigilance » (pas de support Fortinet sur le client gratuit, dernière version gratuite 7.4.3, secrets présents dans le `.intunewin`, fonctions réservées à EMS), l'alternative de détection par règle Registre, et les champs « Comportement de redémarrage » et « Codes de retour ».

### Analyse
- ✅ **Corrige deux points relevés en v1** : le `.reg` est maintenant contrôlé sur *tout* son contenu, et `Uninstall.ps1` ne peut plus viser toute la clé `Tunnels` avec un nom vide.
- ✅ La relance par `Test-Path sysnative` est correcte et ne peut pas boucler : un processus 64 bits ne voit pas `sysnative`.
- ⚠️ **Plus de plan B** si la PSK exportée ne fonctionne pas sur un autre poste. Le seul filet reste le test sur 2 ou 3 postes de l'étape 2.
- ⚠️ **Version de FortiClient** : elle n'est plus contrôlée que par la règle Intune. Si on oublie cette règle en créant l'app, le tunnel est poussé sur des FortiClient trop anciens pour SAML sur IPsec.
- ⚠️ **Ordre des opérations** (hérité de la méthode A de v1) : l'ancien profil SSL est supprimé *avant* de vérifier que le tunnel est présent après l'import. Le risque est faible, car un `reg import` réussi crée la clé.
- ℹ️ Si `FCT-IPsec.reg` est absent du paquet, le script s'arrête bien en code 12, mais le message parle d'un tunnel absent du `.reg`, pas d'un fichier introuvable.
- ℹ️ Les avertissements de la v1 sur la version gratuite (support, 7.4.3, secrets dans le paquet) ne figurent plus dans la documentation.

---

## v1 : version initiale

Première version du paquet : déployer la configuration du tunnel IPsec SAML du FortiClient VPN gratuit avec Intune, sans EMS.

### Contenu
- `DOCUMENTATION.md` (le `README.md` d'origine du paquet) : paramètres à aligner, préparation de l'export, test local avec PsExec, création du `.intunewin`, configuration de l'app Win32 (programme, configuration requise FortiClient ≥ 7.2.4, détection, affectation), mise à jour de la config, codes de sortie, points de vigilance.
- **Méthode A, registre** (`Methode-A-Registre/`) :
  - `Install.ps1` : relance en 64 bits, contrôle de présence et de version de FortiClient, contrôle du `.reg`, `reg import /reg:64`, suppression des anciens profils SSL listés dans `$OldSslTunnelKeys`, contrôle du tunnel, écriture du marqueur (`ConfigVersion`, `Method`, `TunnelName`, `InstalledUtc`).
  - `FCT-IPsec.reg` : modèle à remplacer par l'export du poste de référence.
- **Méthode B, FCConfig** (`Methode-B-FCConfig/`) :
  - `Install.ps1` : comme la méthode A, mais l'import passe par `FCConfig.exe -m vpn -o import` avec mot de passe. L'import est reporté (code **1618**, Intune réessaie) si un VPN FortiClient est connecté, et la console FortiClient est fermée avant l'import.
- `Uninstall.ps1` (identique pour A et B) : supprime le tunnel et la clé de marquage, avec log.
- `Detection/Detect.ps1` : détection personnalisée qui vérifie le marqueur, la version de la config **et** la présence du tunnel.
- Marqueur : `HKLM\SOFTWARE\CLIENT\FortiClientVPN`, où `CLIENT` est à remplacer.
- Codes de sortie : 0, 10, 11, 12, 13, 14, 15, 1618.

### Analyse
- **Méthode A** : le `.reg` est seulement contrôlé sur la *présence* de la clé du tunnel. Un export qui contiendrait d'autres clés, ou des lignes de suppression `[-HKEY_...]`, serait importé sans contrôle.
- **`Uninstall.ps1`** : aucun garde-fou sur `$TunnelName`. Avec une valeur vide, le chemin devient `...\IPSec\Tunnels\` et la suppression viserait **tous** les tunnels IPsec.
- **Méthode B** : le code retour de `FCConfig.exe` est journalisé mais pas contrôlé. Le succès repose uniquement sur la présence du tunnel après l'import. Si le tunnel existait déjà, un import en échec passe donc inaperçu.
- **Méthode B** : le report en cas de VPN connecté repose sur l'état « Up » d'un adaptateur `*Fortinet*`. La documentation demande à juste titre de valider ce comportement sur un poste test, sinon Intune réessaie en boucle.
- **Méthode A** : l'ancien profil SSL est supprimé *avant* de vérifier que le tunnel est présent après l'import. La méthode B fait l'inverse, ce qui est plus sûr. Le risque reste faible, car un `reg import` réussi crée la clé.
