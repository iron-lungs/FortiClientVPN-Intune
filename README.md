# FortiClient VPN (gratuit) : déployer la configuration IPsec / SAML avec Intune

Paquet **Microsoft Intune (app Win32)** qui pousse une configuration de tunnel VPN **standardisée** vers les postes Windows où **FortiClient VPN gratuit** est déjà installé. Il n'y a pas de FortiClient EMS : la version gratuite n'a pas de gestion centralisée.

## Contexte

- **Migration SSL VPN → IPsec** : FortiOS 7.6.3 remplace le mode tunnel SSL VPN par IPsec. Les postes doivent recevoir un nouveau tunnel IPsec, avec authentification **SAML (Microsoft Entra ID)**, et perdre l'ancien profil SSL VPN.
- **FortiClient VPN gratuit** : aucune console ne pousse la config. Fortinet documente une méthode pour les postes non gérés : exporter la clé de registre du tunnel sur un poste de référence, puis l'importer sur les autres.
- **Intune** automatise cet import sur tout le parc : une app Win32 exécute un script PowerShell en contexte Système, et un script de détection vérifie que la config est en place.

Le paquet **n'installe pas FortiClient**. Il ne pousse que la définition du tunnel.

## Contenu du repo (v1)

```
.
├── README.md                <- cette présentation
├── CHANGELOG.md             <- détail et analyse des modifications, version par version
├── DOCUMENTATION.md         <- guide complet : préparation, test, paquet, Intune, codes de sortie
├── Methode-A-Registre/      <- méthode recommandée : import du .reg exporté
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg        <- MODÈLE : à remplacer par ton export
├── Methode-B-FCConfig/      <- plan B : import via FCConfig.exe si la PSK ne passe pas
│   ├── Install.ps1
│   └── Uninstall.ps1
└── Detection/
    └── Detect.ps1           <- script de détection, chargé à part dans Intune
```

## Démarrage rapide

1. Lis **[DOCUMENTATION.md](DOCUMENTATION.md)** : c'est le guide d'utilisation complet du paquet.
2. Renseigne les paramètres en tête des scripts (`$TunnelName`, `$MarkerKey`, `$ConfigVersion`…). Ils doivent être identiques dans Install, Uninstall et Detect.
3. Remplace le modèle `FCT-IPsec.reg` par l'export du tunnel fait sur le poste de référence.
4. Teste en local en SYSTEM et en PowerShell 32 bits, comme le fait l'agent Intune.
5. Crée le `.intunewin` avec `IntuneWinAppUtil.exe`, puis l'app Win32 dans Intune, affectée en **Obligatoire** à un groupe d'appareils pilote.

## Historique des versions

Chaque version correspond à une itération de travail avec Claude. Elle est publiée dans un commit et marquée par un tag git, ce qui permet de lire sur GitHub les modifications exactes d'une version à l'autre.

| Tag | Résumé | Voir |
|---|---|---|
| `v1` | Version initiale : deux méthodes (registre, FCConfig) | [fichiers](https://github.com/iron-lungs/FortiClientVPN-Intune/tree/v1) |

Le détail et l'analyse de chaque version sont dans [CHANGELOG.md](CHANGELOG.md).

> **Deux notions de « version » à ne pas confondre**
> - **Tag `vN` du repo** : l'itération du paquet (scripts et documentation).
> - **`$ConfigVersion` dans les scripts** : la version de la *configuration VPN* déployée sur les postes, lue par la détection Intune. On la change quand on publie un nouvel export du tunnel.

## Sécurité

- Ne committe **jamais** l'export réel `FCT-IPsec.reg` : il contient la PSK du tunnel, chiffrée. Le repo ne contient que le modèle.
- Ne committe **jamais** de mot de passe FCConfig réel (`$ConfPassword`), ni de paquet `.intunewin`. Les fichiers `*.intunewin` et le dossier `out/` sont exclus par `.gitignore`.
- Repo **privé**.
