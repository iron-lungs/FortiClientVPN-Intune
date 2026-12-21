# Changelog

Each version matches one work iteration with Claude. It is published as it came out of that iteration, in one commit marked with a git tag. The remarks in the **Analysis** sections are observations: they do not change the code of the version concerned.

A tag `vN` is the version of the package (scripts and documentation), not that of the VPN configuration deployed on the devices (`$ConfigVersion`): see [Changing the config later](docs/technical-guide.md#changing-the-config-later) in the technical guide.

File and folder names in each entry are those of the time:
- in French in the v1 to v4 entries (`Paquet/`, `POINTS-ATTENTION.md`, `Methode-A-Registre/`…), renamed in v5;
- `DOCUMENTATION.md` and `PITFALLS.md` up to v6, merged into `docs/technical-guide.md` in v7.

## Versions at a glance

| Version | Summary |
|---|---|
| [v8] | Public repository: README "Security" section updated (scripts unchanged) |
| [v7] | Repository structure: a single technical guide in `docs/`, MIT license (scripts unchanged) |
| [v6] | English only: French documents removed (scripts unchanged) |
| [v5] | English version: bilingual documents, scripts commented in English (logic unchanged), files renamed |
| [v4] | **Final version**: added POINTS-ATTENTION.md (now in the technical guide), 12 known pitfalls (scripts unchanged) |
| [v3] | Documentation: Microsoft and Fortinet reference links (scripts unchanged) |
| [v2] | Rewrite: a single package (registry), safeguards, FCConfig removed |
| [v1] | Initial version: two methods (registry, FCConfig) |

Each version links to its changes on GitHub (v1: to its files). Full evolution of the package, from the first version to the final one: [v1 → v4](https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v4) (in French).

---

## [v8]: Public repository

Documentation-only version: the scripts (`Package/` and `Detect.ps1`) are strictly identical to v7. The repository becomes public.

### Changed
- README, "Security" section: the "Private repository" line is replaced by the rule for a public repository. Anything committed is visible to everyone, history included, so the real export and the `.intunewin` packages stay in a private location.
- README: the current version is now v8.

### Analysis
- ✅ No need to redeploy a v7 package already in place: the package does not change, and neither does `$ConfigVersion`.
- ✅ History checked before going public, on 2026-12-21: every version contains only the `.reg` template, never a real export, a PSK or a `.intunewin`. The commits carry a GitHub no-reply e-mail address.
- ℹ️ The v7 remark "it remains private" no longer applies: the MIT license now covers the published content.

---

## [v7]: Repository structure

Documentation-only version: the scripts (`Package/` and `Detect.ps1`) are strictly identical to v6. The repository takes a standard structure: README, CHANGELOG and LICENSE at the root, the documentation in `docs/`.

### Added
- `LICENSE`: MIT license.
- README: a "Requirements" section, and a "License" section with a notice that the project is not affiliated with Fortinet or Microsoft.
- CHANGELOG: the "Versions at a glance" table, and in the title of each version a link to its changes on GitHub.

### Changed
- `DOCUMENTATION.md` and `PITFALLS.md` are merged into a single guide, `docs/technical-guide.md`: what the script changes, values to set, steps, exit codes, config changes, known pitfalls (still numbered 1 to 12), reference links. The text is unchanged, apart from the fixes below.
- In the guide: a table of contents, a reminder at the start of the steps to read the known pitfalls before testing, and reference link subsections no longer numbered.
- README: the version history table moves to the CHANGELOG, and the README only keeps the current version and a link. The note "Two notions of version not to be confused" moves to the guide, under "Changing the config later".

### Fixed
- Pitfall 3: `$TunnelName` must be identical in the 3 scripts, but `$ConfigVersion` only exists in `Install.ps1` and `Detect.ps1`, not in `Uninstall.ps1` (raised in the v4 analysis).
- The reference links no longer refer to "the README" for the steps: they point to the "Steps" section of the guide (raised in the v3 analysis). Pitfall 11 now links to the "Changing the config later" procedure instead of "the README".

### Removed
- `DOCUMENTATION.md` and `PITFALLS.md`: their content is in the guide.
- The tree at the top of the documentation: the README keeps it.

### Analysis
- ✅ No need to redeploy a v6 package already in place: the package does not change, and neither does `$ConfigVersion`.
- ℹ️ Links to `DOCUMENTATION.md` or `PITFALLS.md` saved or shared elsewhere no longer work on `main`. They remain valid on the tags: `DOCUMENTATION.md` from `v1` to `v6`, `PITFALLS.md` in `v5` and `v6`.
- ℹ️ The MIT license only has an effect if the repository is shared: it remains private.

---

## [v6]: English only

Documentation-only version: the scripts (`Package/` and `Detect.ps1`) are strictly identical to v5. The repository is now in English only.

### Removed
- The French documents: `README.fr.md`, `CHANGELOG.fr.md`, `DOCUMENTATION.fr.md`, `PITFALLS.fr.md`.
- The language switcher at the top of each document.
- In the README, the "Languages" section and the `*.fr.md` line of the tree.

### Changed
- README: the version history now includes v6.

### Analysis
- ✅ No need to redeploy a v5 package already in place: the package does not change, and neither does `$ConfigVersion`.
- ℹ️ The v5 maintenance rule (document pairs) no longer applies: each document now exists only once, in English.
- ℹ️ The French versions remain readable in the history: tags `v1` to `v4` (original version, in French) and `v5` (French and English side by side).

---

## [v5]: English version, bilingual repository

The script logic is strictly identical to v4: only the comments and the message texts are translated.

### Renamed
- `Paquet/` → `Package/`.
- `POINTS-ATTENTION.md` → `PITFALLS.fr.md` (French), with its English version `PITFALLS.md`.
- `README.md`, `CHANGELOG.md`, `DOCUMENTATION.md`: the French versions become `README.fr.md`, `CHANGELOG.fr.md` and `DOCUMENTATION.fr.md`. The files without a suffix are now in English.

### Added
- English documentation: `README.md`, `CHANGELOG.md`, `DOCUMENTATION.md`, `PITFALLS.md`. They are faithful translations of the French files: same sections, same links, no change of substance.
- A language switcher at the top of each document.
- In the README, a "Languages" section with the maintenance rule for document pairs.

### Changed
- `Package/Install.ps1` and `Package/Uninstall.ps1`: comments and log messages translated into English, line by line. The code does not change: same lines, same variables, same exit codes.
- `Package/FCT-IPsec.reg`: template comment translated (`<NomDuTunnel>` becomes `<TunnelName>`).
- `Detect.ps1`: unchanged, it was already in English.
- French documents: paths and links updated (`Package/`, `*.fr.md`) and language switcher added. The content is otherwise unchanged, apart from the review commit `c0025d0` (title of pitfall 1 shortened).

### Analysis
- ✅ No need to redeploy a v4 package already in place: the package behaves exactly as in v4, and `$ConfigVersion` does not change.
- ⚠️ The `FortiClientVPN-Config.log` log now contains English messages (`Tunnel '…' in place`, `reg import failed`…). If a search or a monitoring rule relies on the French messages, it must be adapted, or better, rely on the exit codes, which do not change.
- ℹ️ Maintenance rule: each document exists as a pair, `X.md` (English) and `X.fr.md` (French). Any change is made in both files, in the same commit. The scripts exist only once.
- ℹ️ The translation is faithful: the known documentation issues (PITFALLS §3, references to the "README" in DOCUMENTATION) are kept as they are in both languages.

---

## [v4]: final version, pitfalls

Documentation-only version: the scripts (`Paquet/` and `Detect.ps1`) are strictly identical to v2 and v3.

### Added
- **`POINTS-ATTENTION.md`**: 12 known pitfalls, ranked from most to least likely. Each one is presented in three parts: **the risk**, **the symptom** observed and **how to avoid or check it**.
  1. The 32-bit / 64-bit trap: silent redirection to `WOW6432Node`, what protects the package, PsExec test as SYSTEM and in 32-bit.
  2. The exported PSK that does not work on another machine.
  3. Different parameters across the scripts, which cause the Intune error `0x87D1041C` and an endless reinstall loop.
  4. The `.reg` re-saved in an encoding other than regedit's UTF-16.
  5. Test account data present in the export.
  6. Different FortiClient versions across the fleet.
  7. The FortiClient console open during the import.
  8. Endpoint protections: EDR, AppLocker, WDAC (Constrained Language Mode, PsExec blocked).
  9. The Intune application delay (about one hour).
  10. An "Uninstall" assignment made by mistake, which cuts the VPN.
  11. A change on the FortiGate side (PSK, address, IKE), which requires a new export and a new `ConfigVersion`.
  12. The old SSL profile path, not verified.

### Changed
- `DOCUMENTATION.md`: the tree adds `POINTS-ATTENTION.md` ("read before testing"). The rest of the content is unchanged.

### Analysis
- ✅ **Covers most of the risks raised in v2**: no plan B for the PSK (§2), the FortiClient version enforced only by the Intune rule (§6, as a reminder), and the SSL path (§12).
- ⚠️ **§3, minor inconsistency**: the text says that `$TunnelName` **and** `$ConfigVersion` must have the same value in `Install.ps1`, `Uninstall.ps1` and `Detect.ps1`. But `Uninstall.ps1` only contains `$TunnelName`. The exact rule, already correct in `DOCUMENTATION.md`, is: `$TunnelName` in all 3 scripts, `$ConfigVersion` in Install and Detect.
- ℹ️ **§1**: the 64-bit relaunch through `sysnative` only exists in `Install.ps1` and `Uninstall.ps1`. For `Detect.ps1`, the protection comes from `Registry64` and from the Intune setting "run as 32-bit: No".
- ℹ️ **§2**: the "XML import method with the PSK in clear text" to prepare in case of failure matches v1's method B (FCConfig). It can still be read in the history (tag `v1`, folder `Methode-B-FCConfig/`).
- ℹ️ One v1 warning did not come back: **the secrets contained in the `.intunewin`**, that is, the export's PSK, which require limiting Intune admin rights on this app. The repository README mentions it for git, not for Intune.
- ℹ️ The order "SSL profile deleted before the tunnel check", raised in v2, is not mentioned. The risk remains low.

### Summary v1 → v4
The final package is **simpler** (one method, 3 parameters, scripts 2 to 3 times shorter), **safer** (safeguards before any change) and **better documented** (steps, official links, known pitfalls). In return, it **drops the FCConfig method**: if the exported PSK does not work on other machines, v1 remains the basis to start again from.

---

## [v3]: reference links in the documentation

Documentation-only version: the scripts (`Paquet/` and `Detect.ps1`) are strictly identical to v2.

### Added
- In `DOCUMENTATION.md`, a **"Reference links (official Microsoft and Fortinet documentation)"** section: 25 links listed in project order, each with why it is there and what it lets you check in the package.
  1. **Understanding what is deployed (Fortinet)**: free FortiClient VPN, free and EMS licenses, the official deployment method for unmanaged endpoints, the one this package automates.
  2. **FortiGate-side configuration**: SAML over dialup IPsec, which justifies the FortiClient ≥ 7.2.4 prerequisite with IKEv2, a step-by-step example with Entra ID, SSL VPN → IPsec migration (FortiOS 7.6) and the recommended basic configuration.
  3. **Intune and Win32 apps, for a beginner**: overview, full journey of a Win32 app, Intune Management Extension.
  4. **Creating and configuring the Win32 app**: preparing the `.intunewin`, adding the app (requirements, detection rules), assignments, supersedence.
  5. **Checking and troubleshooting**: IME logs, analysis of a failure, remote diagnostics collection, PsExec.
  6. **Technical lines of the script**: WOW64 file system and registry redirection, `reg import`, `RegistryKey.OpenBaseKey`.

### Changed
- Nothing in the code. The existing documentation content (v2) is kept as is; the section is added at the end.

### Analysis
- ✅ **All 25 links respond (HTTP 200), checked on 2026-12-21.** Several are redirected, but they all land on the right page:
  - the Intune pages under `learn.microsoft.com/mem/intune/apps/...` have moved to `.../intune/app-management/deployment/...`. The `#step-3-requirements` and `#step-4-detection-rules` anchors still exist on the new page;
  - on the Fortinet Community, three articles have changed address: licensing, the basic migration configuration, and Entra ID SAML, which moves from the old URL `t5/.../ta-p/307457` to the new article 164015.
- ✅ The Fortinet licensing page still confirms that **7.4.3 is the latest free version** (no free VPN agent in 7.4.4) and that **SAML over IKEv2** is supported by the free agent.
- ℹ️ New on that same page: **FortiClient Standalone v7.4.7** (May 2026), a **paid** version that works **without EMS**. Worth keeping in mind if the free client, stuck on 7.4.3, becomes a problem.
- ℹ️ The links indirectly bring back two warnings removed in v2 (free versions, no central management), but not the one about the secrets in the `.intunewin`.
- ℹ️ The documentation refers to "step 2 of this README" or "steps 3 and 4 of the README": in this repository, that README is `DOCUMENTATION.md`.

---

## [v2]: rewrite as a single package, with safeguards

Complete simplification: a single method (registry import), much shorter scripts, and safeguards that stop everything before the slightest change if a parameter or the `.reg` looks suspicious.

### Structure
| v1 | v2 |
|---|---|
| `Methode-A-Registre/Install.ps1` (136 lines) | `Paquet/Install.ps1` (45 lines) |
| `Methode-A-Registre/Uninstall.ps1` (40 lines) | `Paquet/Uninstall.ps1` (13 lines) |
| `Methode-A-Registre/FCT-IPsec.reg` | `Paquet/FCT-IPsec.reg` |
| `Detection/Detect.ps1` (28 lines) | `Detect.ps1` (14 lines) |
| `Methode-B-FCConfig/` | **removed** |
| `DOCUMENTATION.md` (152 lines) | `DOCUMENTATION.md` (63 lines, rewritten) |

### Added
- **Name safeguard**: `$TunnelName` empty or containing `\` → stop (code 12) in `Install.ps1` **and** `Uninstall.ps1`. Same `\` check on `$OldSslName`.
- **`.reg` safeguard**: every `[...]` key in the file must be the tunnel key or one of its subkeys. Any other key, or a `[-HKEY_...]` deletion line → stop (code 12) before the import.
- An `Install.ps1` header that lists the **only** keys touched by the script, repeated in the doc ("What the script changes, and nothing else").

### Changed
- **Old SSL profile**: `$OldSslTunnelKeys` (a list of full paths) is replaced by `$OldSslName`, a simple name. The path `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<name>` is now written in the script.
- **Marker**: `HKLM\SOFTWARE\CLIENT\FortiClientVPN` (`$MarkerKey` parameter) becomes the fixed key `HKLM\SOFTWARE\FortiClientVPN-Intune`. It now only contains `ConfigVersion`: `Method`, `TunnelName` and `InstalledUtc` are removed.
- **Parameters**: only 3 values remain, `$TunnelName`, `$OldSslName` and `$ConfigVersion`. In `Detect.ps1`, `$ExpectedVersion` is renamed `$ConfigVersion`.
- **64-bit relaunch**: the relaunch now happens if `C:\Windows\sysnative\...\powershell.exe` exists (this path is only visible to a 32-bit process). The `PROCESSOR_ARCHITEW6432` and `FCT_RELAUNCHED` variables are no longer used.
- **Documentation** rewritten in 4 steps: export, local test, package, Win32 app. Install and uninstall commands without `-NonInteractive`.
- **`.reg` template**: shorter comment, which states that the installation stops with code 12 as long as the template is not replaced.

### Removed
- **Method B (FCConfig)** entirely: `$ConfPassword`, closing the FortiClient console, postponing the import if the VPN is connected.
- **FortiClient version check in the script**: only the Intune "Requirements" rule (FortiClient.exe ≥ 7.2.4) enforces it now.
- **Exit codes** 11 (version too old), 15 (FCConfig not found) and 1618 (VPN connected).
- **Uninstall log**: `Uninstall.ps1` no longer writes to `FortiClientVPN-Config.log`.
- **From the doc**: the "Points to watch" section (no Fortinet support for the free client, latest free version 7.4.3, secrets in the `.intunewin`, EMS-only features), the alternative detection through a Registry rule, and the "Device restart behavior" and "Return codes" fields.

### Analysis
- ✅ **Fixes two points raised in v1**: the `.reg` is now checked on *all* of its content, and `Uninstall.ps1` can no longer target the whole `Tunnels` key with an empty name.
- ✅ The relaunch through `Test-Path sysnative` is correct and cannot loop: a 64-bit process does not see `sysnative`.
- ⚠️ **No more plan B** if the exported PSK does not work on another machine. The only safety net left is the test on 2 or 3 machines in step 2.
- ⚠️ **FortiClient version**: it is now only checked by the Intune rule. If this rule is forgotten when creating the app, the tunnel is pushed to FortiClient versions too old for SAML over IPsec.
- ⚠️ **Order of operations** (inherited from v1's method A): the old SSL profile is deleted *before* checking that the tunnel is present after the import. The risk is low, as a successful `reg import` creates the key.
- ℹ️ If `FCT-IPsec.reg` is missing from the package, the script does stop with code 12, but the message talks about a tunnel missing from the `.reg`, not about a file not found.
- ℹ️ The v1 warnings about the free version (support, 7.4.3, secrets in the package) no longer appear in the documentation.

---

## [v1]: initial version

First version of the package: deploying the IPsec SAML tunnel configuration of the free FortiClient VPN with Intune, without EMS.

### Contents
- `DOCUMENTATION.md` (the package's original `README.md`): parameters to align, preparing the export, local test with PsExec, building the `.intunewin`, configuring the Win32 app (program, FortiClient ≥ 7.2.4 requirement, detection, assignment), config update, exit codes, points to watch.
- **Method A, registry** (`Methode-A-Registre/`):
  - `Install.ps1`: 64-bit relaunch, FortiClient presence and version check, `.reg` check, `reg import /reg:64`, deletion of the old SSL profiles listed in `$OldSslTunnelKeys`, tunnel check, writing of the marker (`ConfigVersion`, `Method`, `TunnelName`, `InstalledUtc`).
  - `FCT-IPsec.reg`: template to replace with the export from the reference machine.
- **Method B, FCConfig** (`Methode-B-FCConfig/`):
  - `Install.ps1`: like method A, but the import goes through `FCConfig.exe -m vpn -o import` with a password. The import is postponed (code **1618**, Intune retries) if a FortiClient VPN is connected, and the FortiClient console is closed before the import.
- `Uninstall.ps1` (identical for A and B): deletes the tunnel and the marker key, with a log.
- `Detection/Detect.ps1`: custom detection that checks the marker, the config version **and** the presence of the tunnel.
- Marker: `HKLM\SOFTWARE\CLIENT\FortiClientVPN`, where `CLIENT` is to be replaced.
- Exit codes: 0, 10, 11, 12, 13, 14, 15, 1618.

### Analysis
- **Method A**: the `.reg` is only checked for the *presence* of the tunnel key. An export that contained other keys, or `[-HKEY_...]` deletion lines, would be imported unchecked.
- **`Uninstall.ps1`**: no safeguard on `$TunnelName`. With an empty value, the path becomes `...\IPSec\Tunnels\` and the deletion would target **all** IPsec tunnels.
- **Method B**: the `FCConfig.exe` return code is logged but not checked. Success relies only on the presence of the tunnel after the import. If the tunnel already existed, a failed import therefore goes unnoticed.
- **Method B**: postponing the import when the VPN is connected relies on the "Up" state of a `*Fortinet*` adapter. The documentation rightly asks to validate this behavior on a test machine, otherwise Intune retries endlessly.
- **Method A**: the old SSL profile is deleted *before* checking that the tunnel is present after the import. Method B does the opposite, which is safer. The risk remains low, as a successful `reg import` creates the key.

[v8]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v7...v8
[v7]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v6...v7
[v6]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v5...v6
[v5]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v4...v5
[v4]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v3...v4
[v3]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v2...v3
[v2]: https://github.com/iron-lungs/FortiClientVPN-Intune/compare/v1...v2
[v1]: https://github.com/iron-lungs/FortiClientVPN-Intune/tree/v1
