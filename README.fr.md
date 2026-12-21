# FortiClient VPN (gratuit) : déployer la configuration IPsec / SAML avec Intune

[English](README.md) · **Français**

Paquet **Microsoft Intune (app Win32)** qui pousse une configuration de tunnel VPN **standardisée** vers les postes Windows où **FortiClient VPN gratuit** est déjà installé. Il n'y a pas de FortiClient EMS : la version gratuite n'a pas de gestion centralisée.

## Contexte

- **Migration SSL VPN → IPsec** : FortiOS 7.6.3 remplace le mode tunnel SSL VPN par IPsec. Les postes doivent recevoir un nouveau tunnel IPsec, avec authentification **SAML (Microsoft Entra ID)**, et perdre l'ancien profil SSL VPN.
- **FortiClient VPN gratuit** : aucune console ne pousse la config. Fortinet documente une méthode pour les postes non gérés : exporter la clé de registre du tunnel sur un poste de référence, puis l'importer sur les autres.
- **Intune** automatise cet import sur tout le parc : une app Win32 exécute un script PowerShell en contexte Système, et un script de détection vérifie que la config est en place.

Le paquet **n'installe pas FortiClient**. Il ne pousse que la définition du tunnel.

## Contenu du repo (v5)

```
.
├── README.fr.md             <- cette présentation
├── CHANGELOG.fr.md          <- détail et analyse des modifications, version par version
├── DOCUMENTATION.fr.md      <- guide complet : ce que le script modifie, valeurs à renseigner, étapes,
│                               codes de sortie, liens de référence Microsoft et Fortinet
├── PITFALLS.fr.md           <- à lire avant le test : 12 pièges connus, symptômes et vérifications
├── *.md (sans .fr)          <- version anglaise de chaque document
├── Package/                 <- ce dossier devient le .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg        <- MODÈLE : à remplacer par ton export
└── Detect.ps1               <- script de détection, chargé à part dans Intune
```

## Démarrage rapide

1. Lis **[DOCUMENTATION.fr.md](DOCUMENTATION.fr.md)** : c'est le guide d'utilisation complet du paquet. Sa dernière section, « Liens de référence », renvoie vers la documentation officielle Microsoft et Fortinet de chaque étape.
2. Renseigne les 3 valeurs en tête des scripts : `$TunnelName` (dans Install, Uninstall et Detect), `$OldSslName` (dans Install), `$ConfigVersion` (dans Install et Detect).
3. Remplace le modèle `Package/FCT-IPsec.reg` par l'export regedit du tunnel fait sur le poste de référence.
4. Lis **[PITFALLS.fr.md](PITFALLS.fr.md)**, puis teste en local en SYSTEM et en PowerShell 32 bits, comme le fait l'agent Intune. Vérifie ensuite la connexion SAML sur 2 ou 3 autres postes.
5. Crée le `.intunewin` à partir de `Package/` avec `IntuneWinAppUtil.exe`, puis l'app Win32 dans Intune, affectée en **Obligatoire** à un groupe d'appareils pilote.

## Historique des versions

Chaque version correspond à une itération de travail avec Claude. Elle est publiée dans un commit et marquée par un tag git, ce qui permet de lire sur GitHub les modifications exactes d'une version à l'autre.

| Tag | Résumé | Voir |
|---|---|---|
| `v1` | Version initiale : deux méthodes (registre, FCConfig) | [fichiers](https://github.com/iron-lungs/FortiClientVPN-Intune/tree/v1) |
| `v2` | Réécriture : un seul paquet (registre), garde-fous, FCConfig retiré | [modifications v1 → v2](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v2) |
| `v3` | Documentation : liens de référence Microsoft et Fortinet (scripts inchangés) | [modifications v2 → v3](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v2...v3) |
| `v4` | **Version finale** : ajout de POINTS-ATTENTION.md (aujourd'hui PITFALLS), 12 pièges connus (scripts inchangés) | [modifications v3 → v4](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v3...v4) |
| `v5` | Version anglaise : documents bilingues, scripts commentés en anglais (logique inchangée), fichiers renommés | [modifications v4 → v5](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v4...v5) |

Évolution complète du paquet, de la première version à la version finale : [v1 → v4](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v4) (en français : la version anglaise commence en v5).

Le détail et l'analyse de chaque version sont dans [CHANGELOG.fr.md](CHANGELOG.fr.md).

> **Deux notions de « version » à ne pas confondre**
> - **Tag `vN` du repo** : l'itération du paquet (scripts et documentation).
> - **`$ConfigVersion` dans les scripts** : la version de la *configuration VPN* déployée sur les postes, lue par la détection Intune. On la change quand on publie un nouvel export du tunnel.

## Langues

- Chaque document existe en anglais (`X.md`) et en français (`X.fr.md`).
- Les scripts n'existent qu'une fois, commentés en anglais.
- Règle de maintenance : toute modification d'un document se fait dans les deux fichiers de la paire, dans le même commit.

## Sécurité

- Ne committe **jamais** l'export réel `FCT-IPsec.reg` : il contient la PSK du tunnel, chiffrée. Le repo ne contient que le modèle.
- Ne committe **jamais** de paquet `.intunewin` : il embarque l'export réel. Les fichiers `*.intunewin` et le dossier `out/` sont exclus par `.gitignore`.
- Repo **privé**.
