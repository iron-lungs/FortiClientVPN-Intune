# Free FortiClient VPN: deploy the IPsec / SAML configuration with Intune

A **Microsoft Intune (Win32 app)** package that pushes a **standardized** VPN tunnel configuration to Windows devices where the **free FortiClient VPN** is already installed. There is no FortiClient EMS: the free version has no central management.

## Context

- **SSL VPN → IPsec migration**: FortiOS 7.6.3 replaces SSL VPN tunnel mode with IPsec. Devices must receive a new IPsec tunnel, with **SAML (Microsoft Entra ID)** authentication, and lose the old SSL VPN profile.
- **Free FortiClient VPN**: no console pushes the config. Fortinet documents a method for unmanaged endpoints: export the tunnel's registry key on a reference machine, then import it on the others.
- **Intune** automates this import across the fleet: a Win32 app runs a PowerShell script in System context, and a detection script checks that the config is in place.

The package **does not install FortiClient**. It only pushes the tunnel definition.

## Requirements

- Windows devices joined to Entra ID and enrolled in Intune.
- The **free FortiClient VPN 7.2.4 or later**, already installed on the devices: SAML over IPsec requires at least 7.2.4, with IKEv2. The latest free version is **7.4.3**.
- On the FortiGate, a dialup IPsec tunnel (IKEv2) with SAML authentication (Microsoft Entra ID).
- A reference machine where the tunnel is configured and tested, to export it.
- `IntuneWinAppUtil.exe` (Microsoft Win32 Content Prep Tool) to build the package, and Sysinternals PsExec for the local test.

## Repository structure

```
.
├── README.md                 <- this overview
├── CHANGELOG.md              <- every version: changes, analysis, link to the diff
├── LICENSE                   <- MIT license
├── docs/
│   └── technical-guide.md    <- full guide: what the script changes, values to set, steps,
│                                exit codes, known pitfalls, reference links
├── Package/                  <- this folder becomes the .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg         <- TEMPLATE: replace it with your export
└── Detect.ps1                <- detection script, uploaded separately in Intune
```

## Quick start

1. Read the **[technical guide](docs/technical-guide.md)**: it is the package's full user guide. Its last section, "Reference links", points to the official Microsoft and Fortinet documentation for each step.
2. Set the [3 values](docs/technical-guide.md#the-3-values-to-set) at the top of the scripts: `$TunnelName` (in Install, Uninstall and Detect), `$OldSslName` (in Install), `$ConfigVersion` (in Install and Detect).
3. Replace the `Package/FCT-IPsec.reg` template with the regedit export of the tunnel made on the reference machine.
4. Read the [known pitfalls](docs/technical-guide.md#known-pitfalls), then test locally as SYSTEM and in 32-bit PowerShell, as the Intune agent does. Then check the SAML connection on 2 or 3 other machines.
5. Build the `.intunewin` from `Package/` with `IntuneWinAppUtil.exe`, then create the Win32 app in Intune, assigned as **Required** to a pilot device group.

## Versions

Current version: **v8**. Each version matches one work iteration with Claude, published in one commit and marked with a git tag (`v1` to `v8`). The [CHANGELOG](CHANGELOG.md) details and analyzes each version, with a link to its exact changes. Versions v1 to v4 are in French: the English version starts at v5.

A tag `vN` is the version of the package, not that of the VPN configuration deployed on the devices (`$ConfigVersion`): see [Changing the config later](docs/technical-guide.md#changing-the-config-later).

## Security

- **Never** commit the real `FCT-IPsec.reg` export: it contains the tunnel's PSK, encrypted. The repository only contains the template.
- **Never** commit a `.intunewin` package: it embeds the real export. `*.intunewin` files and the `out/` folder are excluded by `.gitignore`.
- **Public** repository: anything committed is visible to everyone, history included. Keep your real export and your `.intunewin` packages in a private location.

## License

[MIT](LICENSE).

This project is not affiliated with Fortinet or Microsoft. FortiClient, FortiGate, Microsoft Intune and Microsoft Entra ID are trademarks of their respective owners.
