# Free FortiClient VPN: push the IPsec tunnel with Intune (no EMS)

**English** · [Français](DOCUMENTATION.fr.md)

```
FortiClientVPN-Intune/
├── Package/             <- this folder becomes the .intunewin
│   ├── Install.ps1
│   ├── Uninstall.ps1
│   └── FCT-IPsec.reg    <- TEMPLATE: replace it with your export
├── Detect.ps1           <- uploaded separately in Intune (detection rule)
└── PITFALLS.md          <- read before testing: known pitfalls and checks
```

## What the script changes, and nothing else

| Key (HKLM, 64-bit view) | Action |
|---|---|
| `SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<TunnelName>` | .reg import |
| `SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\<OldSslName>` | Deleted, only if `$OldSslName` is set |
| `SOFTWARE\FortiClientVPN-Intune` | Marker created by the script, read by the detection |

Safeguards:
- rejected if the tunnel name is empty or contains `\`;
- rejected if the .reg contains any key other than the tunnel's, or a deletion line.

In both cases, the script stops before changing anything.

## The 3 values to set

| Variable | Files | Where to find it |
|---|---|---|
| `$TunnelName` | Install, Uninstall, Detect | Name of the IPsec tunnel in the FortiClient drop-down list, identical to the subkey name in regedit |
| `$OldSslName` | Install | Name of the old SSL VPN profile in FortiClient. Check in regedit that it is indeed under `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\`. If it is somewhere else, fix this path in Install.ps1. Leave `''` to delete nothing. |
| `$ConfigVersion` | Install, Detect | `1.0` to start with, change it for every new config |

## Steps

1. **Export**: on the reference machine, in regedit, right-click `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\<TunnelName>` > Export. The file replaces `Package\FCT-IPsec.reg`.
2. **Local test** as SYSTEM and in 32-bit, like the Intune agent (Sysinternals PsExec):
   ```bat
   psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Package\Install.ps1
   ```
   Read the log `C:\ProgramData\Microsoft\IntuneManagementExtension\Logs\FortiClientVPN-Config.log`, then check the SAML connection **on 2 or 3 machines other than the reference machine**. This test tells you whether the exported PSK works elsewhere.
3. **Package**: `IntuneWinAppUtil.exe -c .\Package -s Install.ps1 -o .\out -q`
4. **Win32 app in Intune**
   - Install command: `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Install.ps1`
   - Uninstall command: `powershell.exe -ExecutionPolicy Bypass -NoProfile -File .\Uninstall.ps1`
   - Install behavior: **System**
   - Requirements > File rule: `C:\Program Files\Fortinet\FortiClient`, `FortiClient.exe`, Version **≥ 7.2.4**, associated with a 32-bit app on 64-bit clients: **No**
   - Detection: **custom script** `Detect.ps1`, run script as 32-bit process on 64-bit clients: **No**
   - Assignment: pilot **device** group, as **Required**

## Exit codes

| Code | Meaning |
|---|---|
| 0 | OK |
| 10 | FortiClient not found |
| 12 | Parameter or .reg rejected by the safeguards (nothing was changed) |
| 13 | `reg import` failed |
| 14 | Tunnel missing after import |

## Changing the config later

New export, `$ConfigVersion` set to `1.1` in Install.ps1 **and** Detect.ps1, new .intunewin, new app that **supersedes** the old one, without ticking "Uninstall previous version".

---

## Reference links (official Microsoft and Fortinet documentation)

Listed in project order. For each link: why it is here, and what it lets you check in this package.

### 1. Understanding what is deployed (Fortinet side)

- **[FortiClient: standalone VPN client (free version)](https://docs.fortinet.com/document/forticlient/7.2.6/administration-guide/269779)**
  Why: the official documentation of the free version. It confirms that there is **no central management**, hence the need to go through Intune and the registry, and that the free version **supports SAML**.

- **[Technical Tip: FortiClient licensing and support](https://community.fortinet.com/forticlient-4/technical-tip-forticlient-licensing-and-support-98055)**
  Why: the difference between the free version and the EMS-licensed version. It states that **versions 7.4.4 and 7.4.5 have no free VPN agent** and that you must stay on **7.4.3**: check this before choosing the version installed across the fleet.

- **[Technical Tip: Deploy the FortiClient VPN configuration in unmanaged endpoints](https://community.fortinet.com/forticlient-4/technical-tip-deploy-the-forticlient-vpn-configuration-in-unmanaged-endpoints-190744)**
  Why: **this is the method used by this package**. Fortinet describes exporting the `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels` key on one machine, then importing it on the others. This package only automates these steps with Intune.

### 2. VPN configuration on the FortiGate (to check the tunnel)

- **[SAML-based authentication for FortiClient remote access dialup IPsec VPN clients](https://docs.fortinet.com/document/fortigate/latest/administration-guide/951346/saml-based-authentication-for-forticlient-remote-access-dialup-ipsec-vpn-clients)**
  Why: the reference documentation for IPsec with SAML. It gives the prerequisite behind the Intune rule "FortiClient ≥ 7.2.4": **SAML over IPsec is only supported from FortiClient 7.2.4 onwards, and only with IKEv2**.

- **[Technical Tip: How to configure Microsoft Entra ID SAML with dial-up IPsec VPN](https://community.fortinet.com/t5/FortiGate/Technical-Tip-How-to-configure-Microsoft-Entra-ID-SAML/ta-p/307457)**
  Why: the step-by-step example with **Entra ID** (enterprise application, `ike-saml-server`, group, phase 1). Compare it with the FortiGate config if the connection fails after the deployment.

- **[SSL VPN tunnel mode to IPsec VPN migration (FortiOS 7.6)](https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/155142)**
  Why: explains why SSL VPN is being dropped (tunnel mode replaced by IPsec in 7.6.3) and links to the full migration guide, including the client side.

- **[Technical Tip: Recommended basic configuration for SSL VPN to IPsec VPN migration with SAML authentication](https://community.fortinet.com/fortigate-3/technical-tip-recommended-basic-configuration-for-ssl-vpn-to-ipsec-vpn-migration-with-saml-authentication-205467)**
  Why: the basic configuration Fortinet recommends for an SSL to IPsec migration with SAML. Useful to check that the FortiGate config follows the recommendations.

### 3. Understanding Intune and Win32 apps (for a beginner)

- **[Win32 app management in Microsoft Intune](https://learn.microsoft.com/intune/app-management/deployment/win32)**
  Why: the overview of "Win32 apps", the app type used here. It explains what they are and what the prerequisites are (devices joined to Entra ID and enrolled in Intune).

- **[Support Tip: flow behind deployment, delivery and processing of a Win32 app](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/develop-deliver-working-win32-app-via-intune)**
  Why: **the best starting point for a beginner**. A diagram shows the full path, from the Intune console to the script running on the device. Microsoft also advises **testing the installation manually before going through Intune** (step 2 of this README).

- **[Intune Management Extension (IME)](https://learn.microsoft.com/intune/device-management/tools/management-extension-windows)**
  Why: the IME is the agent that runs `Install.ps1` and `Detect.ps1` on the device. This page explains when it gets installed, under which service name it appears and how it syncs.

### 4. Creating and configuring the Win32 app (steps 3 and 4 of the README)

- **[Prepare Win32 app content for upload](https://learn.microsoft.com/mem/intune/apps/apps-win32-prepare)** and **[Microsoft Win32 Content Prep Tool (Microsoft GitHub)](https://github.com/Microsoft/Microsoft-Win32-Content-Prep-Tool)**
  Why: how to turn the `Package\` folder into a `.intunewin` file with `IntuneWinAppUtil.exe`, and what the `-c`, `-s`, `-o` and `-q` options mean.

- **[Add, assign and monitor a Win32 app](https://learn.microsoft.com/mem/intune/apps/apps-win32-add)**
  Why: **the main page to check each field** of step 4: install and uninstall commands, "System" behavior, return codes. Two sections in particular:
  - [Requirements](https://learn.microsoft.com/mem/intune/apps/apps-win32-add#step-3-requirements): the "FortiClient.exe ≥ 7.2.4" rule.
  - [Detection rules](https://learn.microsoft.com/mem/intune/apps/apps-win32-add#step-4-detection-rules): why `Detect.ps1` must **return code 0 and write text** for Intune to consider the app installed.

- **[Assign apps to groups](https://learn.microsoft.com/mem/intune/apps/apps-deploy)**
  Why: the difference between **Required**, **Available** and **Uninstall**, and what happens when a device receives several conflicting assignments. Useful to understand why the app is assigned as Required to a device group, and when `Uninstall.ps1` runs.

- **[Add Win32 app supersedence](https://learn.microsoft.com/mem/intune/apps/apps-win32-supersedence)**
  Why: the "Changing the config later" procedure. It explains how a new version replaces the old one, and what the "Uninstall previous version" option does.

### 5. Checking and troubleshooting on the device

- **[Troubleshoot Win32 app issues](https://learn.microsoft.com/mem/intune/apps/apps-win32-troubleshoot)**
  Why: where the IME logs are (`C:\ProgramData\Microsoft\IntuneManagementExtension\Logs`, the same folder as this script's log) and how to read them with CMTrace.

- **[Troubleshooting Win32 app installations with Intune](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/troubleshoot-win32-app-install)**
  Why: the method to analyze a failed installation from the diagnostic files, with the "Collect diagnostics" button on the app.

- **[Collect diagnostics from an Intune managed device](https://learn.microsoft.com/mem/intune/remote-actions/collect-diagnostics)**
  Why: to retrieve a device's logs **remotely, without disturbing the user**. The `FortiClientVPN-Config.log` log is in the collected folder.

- **[PsExec (Sysinternals)](https://learn.microsoft.com/sysinternals/downloads/psexec)**
  Why: the Microsoft tool used in step 2 to run the script **as the SYSTEM account**, as Intune does. This reproduces the real conditions before the deployment.

### 6. Understanding what the script does (technical lines)

- **[File System Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/file-system-redirector)**
  Why: explains the `sysnative` path in the 2 lines that relaunch the script in 64-bit. This path is only visible to a 32-bit program (like the Intune agent) and gives it access to the real 64-bit PowerShell.

- **[Registry Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/registry-redirector)**
  Why: explains **why a 32-bit script would write to `WOW6432Node`**, where FortiClient does not read its config. This is the reason for the 64-bit relaunch, `/reg:64` and `Registry64` in the scripts.

- **[reg import](https://learn.microsoft.com/windows-server/administration/windows-commands/reg-import)**
  Why: the command that imports the `.reg`. Use it to check what the `/reg:64` option means (64-bit registry view) and the return codes (0 = success, 1 = failure), which the script tests (code 13).

- **[RegistryKey.OpenBaseKey (.NET)](https://learn.microsoft.com/dotnet/api/microsoft.win32.registrykey.openbasekey)**
  Why: the function used in all three scripts to read and write the registry **in a forced 64-bit view**, whatever mode PowerShell runs in. It is a second safety net on top of the 64-bit relaunch.
