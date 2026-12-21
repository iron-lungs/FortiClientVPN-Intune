# Free FortiClient VPN: deploy the IPsec / SAML configuration with Intune

**English** · [Français](README.fr.md)

A **Microsoft Intune (Win32 app)** package that pushes a **standardized** VPN tunnel configuration to Windows devices where the **free FortiClient VPN** is already installed. There is no FortiClient EMS: the free version has no central management.

## Context

- **SSL VPN → IPsec migration**: FortiOS 7.6.3 replaces SSL VPN tunnel mode with IPsec. Devices must receive a new IPsec tunnel, with **SAML (Microsoft Entra ID)** authentication, and lose the old SSL VPN profile.
- **Free FortiClient VPN**: no console pushes the config. Fortinet documents a method for unmanaged endpoints: export the tunnel's registry key on a reference machine, then import it on the others.
- **Intune** automates this import across the fleet: a Win32 app runs a PowerShell script in System context, and a detection script checks that the config is in place.

The package **does not install FortiClient**. It only pushes the tunnel definition.

## Repository contents (v5)

```
.
├── README.md                <- this overview
├── CHANGELOG.md             <- details and analysis of the changes, version by version
├── DOCUMENTATION.md         <- full guide: what the script changes, values to set, steps,
│                               exit codes, Microsoft and Fortinet reference links
├── PITFALLS.md              <- read before testing: 12 known pitfalls, symptoms and checks
├── *.fr.md                  <- French version of each document
├── Package/                 <- this folder becomes the .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg        <- TEMPLATE: replace it with your export
└── Detect.ps1               <- detection script, uploaded separately in Intune
```

## Quick start

1. Read **[DOCUMENTATION.md](DOCUMENTATION.md)**: it is the package's full user guide. Its last section, "Reference links", points to the official Microsoft and Fortinet documentation for each step.
2. Set the 3 values at the top of the scripts: `$TunnelName` (in Install, Uninstall and Detect), `$OldSslName` (in Install), `$ConfigVersion` (in Install and Detect).
3. Replace the `Package/FCT-IPsec.reg` template with the regedit export of the tunnel made on the reference machine.
4. Read **[PITFALLS.md](PITFALLS.md)**, then test locally as SYSTEM and in 32-bit PowerShell, as the Intune agent does. Then check the SAML connection on 2 or 3 other machines.
5. Build the `.intunewin` from `Package/` with `IntuneWinAppUtil.exe`, then create the Win32 app in Intune, assigned as **Required** to a pilot device group.

## Version history

Each version matches one work iteration with Claude. It is published in one commit and marked with a git tag, so you can read on GitHub the exact changes from one version to the next.

| Tag | Summary | View |
|---|---|---|
| `v1` | Initial version: two methods (registry, FCConfig) | [files](https://github.com/iron-lungs/FortiClientVPN-Intune/tree/v1) |
| `v2` | Rewrite: a single package (registry), safeguards, FCConfig removed | [changes v1 → v2](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v2) |
| `v3` | Documentation: Microsoft and Fortinet reference links (scripts unchanged) | [changes v2 → v3](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v2...v3) |
| `v4` | **Final version**: added POINTS-ATTENTION.md (now PITFALLS), 12 known pitfalls (scripts unchanged) | [changes v3 → v4](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v3...v4) |
| `v5` | English version: bilingual documents, scripts commented in English (logic unchanged), files renamed | [changes v4 → v5](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v4...v5) |

Full evolution of the package, from the first version to the final one: [v1 → v4](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v4) (in French: the English version starts at v5).

The details and analysis of each version are in [CHANGELOG.md](CHANGELOG.md).

> **Two notions of "version" not to be confused**
> - **Repository tag `vN`**: the iteration of the package (scripts and documentation).
> - **`$ConfigVersion` in the scripts**: the version of the *VPN configuration* deployed on the devices, read by the Intune detection. You change it when you publish a new export of the tunnel.

## Languages

- Every document exists in English (`X.md`) and in French (`X.fr.md`).
- The scripts exist only once, commented in English.
- Maintenance rule: any change to a document is made in both files of the pair, in the same commit.

## Security

- **Never** commit the real `FCT-IPsec.reg` export: it contains the tunnel's PSK, encrypted. The repository only contains the template.
- **Never** commit a `.intunewin` package: it embeds the real export. `*.intunewin` files and the `out/` folder are excluded by `.gitignore`.
- **Private** repository.
