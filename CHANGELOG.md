# Changelog

Chaque version est publiée telle qu'elle est sortie de l'itération de travail correspondante. Les remarques de la rubrique **Analyse** sont des observations : elles ne modifient pas le code de la version concernée.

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
