# Technical guide: push the free FortiClient VPN IPsec tunnel with Intune (no EMS)

The package's full user guide: what it changes on the devices, the values to set, the deployment steps, the known pitfalls, and the official Microsoft and Fortinet documentation behind each step. For an overview, see the [README](../README.md).

## Contents

- [What the script changes, and nothing else](#what-the-script-changes-and-nothing-else)
- [The 3 values to set](#the-3-values-to-set)
- [Steps](#steps)
- [Exit codes](#exit-codes)
- [Changing the config later](#changing-the-config-later)
- [Known pitfalls](#known-pitfalls)
- [Reference links](#reference-links-official-microsoft-and-fortinet-documentation)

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

> Read the [known pitfalls](#known-pitfalls) before testing (step 2): each one comes with its symptom and how to check it.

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

> **Two notions of "version" not to be confused**
> - **Repository tag `vN`**: the iteration of the package (scripts and documentation).
> - **`$ConfigVersion` in the scripts**: the version of the *VPN configuration* deployed on the devices, read by the Intune detection. You change it when you publish a new export of the tunnel.

---

## Known pitfalls

Each point follows the same structure: **the risk**, **the symptom** (what you observe), **how to avoid or check it**.
Points are ranked from most to least likely.

### 1. ⚠️ The 32-bit / 64-bit trap

#### The risk
A 64-bit Windows has **two views of the registry**:

| Program that writes | Where it actually lands | Does FortiClient (64-bit) see it? |
|---|---|---|
| 64-bit | `HKLM\SOFTWARE\Fortinet\...` | ✅ Yes |
| 32-bit | `HKLM\SOFTWARE\WOW6432Node\Fortinet\...` | ❌ No |

The redirection is **silent**: Windows reports neither an error nor a warning.

**The Intune agent (IME) is a 32-bit program.** By default, it therefore runs PowerShell in 32-bit.

#### The symptom
- The script ends successfully and Intune shows "Installed".
- The tunnel does not appear in FortiClient.
- The "manual" test worked, because a PowerShell console opened the normal way is 64-bit.

#### What protects this package
1. The 2 `sysnative` lines at the start of the scripts: in 32-bit, the script relaunches itself in 64-bit. The `C:\Windows\sysnative` path only exists for a 32-bit program.
2. `reg import ... /reg:64` forces the 64-bit view for the import.
3. `OpenBaseKey(..., 'Registry64')` forces the 64-bit view for reads and writes in the scripts.

#### How to check
Test as **SYSTEM** (the account used by Intune) and in **32-bit PowerShell** (like the IME):
```bat
psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Package\Install.ps1
```
> The names are misleading: `SysWOW64` contains the **32-bit** programs and `System32` contains the **64-bit** ones.

Then in regedit:
- ✅ the tunnel must appear under `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\`
- ❌ it must **not** appear under `HKLM\SOFTWARE\WOW6432Node\Fortinet\...`

To find out which mode a console runs in: `[Environment]::Is64BitProcess` (`True` = 64-bit).

#### Why also test as SYSTEM
The SYSTEM account has neither your profile, nor your network drives, nor your environment variables (its temporary folder is `C:\Windows\Temp`). A script that works in your admin console can fail under SYSTEM.

---

### 2. The exported PSK does not work on another machine

**The risk**: in the registry, the pre-shared key (PSK) is encrypted. According to feedback from the Fortinet community, this encryption might depend on the machine. Other admins say the export works as is.
**The symptom**: on a machine other than the reference machine, the tunnel appears in FortiClient but the connection fails (the IKE phase does not come up). The FortiGate log shows a phase 1 authentication failure.
**How to check**: test the SAML connection on **2 or 3 machines other than** the reference machine before any wide deployment. If it fails, another method is needed (XML import with the PSK in clear text), to be prepared separately.

---

### 3. Different parameters across the 3 scripts

**The risk**: `$TunnelName` must have **the same value** in `Install.ps1`, `Uninstall.ps1` and `Detect.ps1`, and `$ConfigVersion` **the same value** in `Install.ps1` and `Detect.ps1` (it does not exist in `Uninstall.ps1`).
**The symptom**: the installation succeeds, but Intune shows a failure such as "the application was not detected after installation completed successfully" (usually code `0x87D1041C`). As the app stays "not detected", Intune reinstalls it at every cycle.
**How to avoid it**: after every change, review the three headers side by side. Run `Detect.ps1` on the test machine: it must print a line of text.

---

### 4. The .reg file edited or re-saved in another encoding

**The risk**: regedit exports in **UTF-16** (header `Windows Registry Editor Version 5.00`). If you open the file in an editor and re-save it as UTF-8, the import may fail or misread the values.
**The symptom**: the script returns code 13 (`reg import` failed), or the tunnel is created with unreadable values.
**How to avoid it**: do not edit the `.reg`. If you need to read it, use an editor that keeps the original encoding, or redo the export from regedit.

---

### 5. Test account data in the export

**The risk**: if the tunnel on the reference machine was used with your test account, the export may contain values specific to that account (remembered user name, "save" options).
**The symptom**: every user sees the test account name pre-filled.
**How to avoid it**: before the export, **untick any credential saving** in the profile. After the export, go through the `.reg` and check that it contains no user name or email address.

---

### 6. Different FortiClient versions across the fleet

**The risk**: the format of the tunnel key may change from one FortiClient version to another. An export made on 7.4.3 is not necessarily read the same way by a 7.2.x.
**The symptom**: the tunnel is present but incomplete or misinterpreted, on some machines only.
**How to avoid it**: list the versions present across the fleet (Intune discovered apps inventory). Make the export from the most common version and test one machine of each version. As a reminder: SAML over IPsec requires at least 7.2.4 (requirement rule), and the latest free version is 7.4.3.

---

### 7. FortiClient console open during the import

**The risk**: not confirmed, but some applications rewrite their in-memory configuration when they close, which would overwrite the import.
**The symptom**: the tunnel appears, then disappears or reverts to the old state after FortiClient is closed or reopened.
**How to check**: on the test machine, run the installation **with the console open**, then close and reopen FortiClient and check that the tunnel is still there. In any case, users may need to reopen the console to see the new tunnel.

---

### 8. Endpoint security: EDR, AppLocker, WDAC

**The risk**:
- **PsExec** (used for the SYSTEM test) is often detected or blocked by EDRs, Sophos included, because attackers use it too.
- On a hardened machine (AppLocker or WDAC), PowerShell may switch to **Constrained Language Mode**. The scripts' .NET calls (`[Microsoft.Win32.RegistryKey]::OpenBaseKey`) may then be blocked.
- An EDR may also flag a PowerShell script that modifies the registry as SYSTEM.

**The symptom**: PsExec blocked or quarantined, the script failing with a constrained language error, or an alert on the EDR side.
**How to avoid it**: warn the security team or the SOC before the test. If needed, plan a temporary exclusion for PsExec on the test machine. Check with the client whether AppLocker or WDAC is active.

---

### 9. Intune application delay

**The risk**: the Intune agent checks for new Win32 apps roughly **every hour**, or when the service or the machine restarts. The machine must be powered on and connected.
**The symptom**: "nothing happens" right after the assignment.
**How to avoid it**: allow for a delay, it is not a failure. To speed things up on a pilot machine, restart it or restart the `IntuneManagementExtension` service. The "Sync" button does not always trigger the IME.

---

### 10. "Uninstall" assignment made by mistake

**The risk**: `Uninstall.ps1` deletes the tunnel. An "Uninstall" assignment on the wrong group **cuts VPN access** for the users concerned.
**The symptom**: the tunnel disappears from FortiClient on a whole group of machines.
**How to avoid it**: assign only to dedicated **device groups** (pilot, then production). Use "Uninstall" only for a deliberate rollback.

---

### 11. Change on the FortiGate side (PSK, address, ports)

**The risk**: the deployed config is a snapshot of the tunnel at export time. If the PSK, the gateway address or the IKE settings change on the FortiGate, the machines do not follow.
**The symptom**: failed connections across the whole fleet after a FortiGate change.
**How to avoid it**: for any change on the FortiGate side, redo the export, move to `ConfigVersion` 1.1 and publish a new version of the app ([Changing the config later](#changing-the-config-later) procedure).

---

### 12. Old SSL profile path not verified

**The risk**: the `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\` path used to delete the old profile has not been verified on your FortiClient version.
**The symptom**: the old SSL profile remains visible in FortiClient. This is harmless: if the path is wrong, the script deletes nothing.
**How to check**: in regedit on the reference machine, find where the SSL profile actually is and fix the path in `Install.ps1` if needed.

---

## Reference links (official Microsoft and Fortinet documentation)

Listed in project order. For each link: why it is here, and what it lets you check in this package.

### Understanding what is deployed (Fortinet side)

- **[FortiClient: standalone VPN client (free version)](https://docs.fortinet.com/document/forticlient/7.2.6/administration-guide/269779)**
  Why: the official documentation of the free version. It confirms that there is **no central management**, hence the need to go through Intune and the registry, and that the free version **supports SAML**.

- **[Technical Tip: FortiClient licensing and support](https://community.fortinet.com/forticlient-4/technical-tip-forticlient-licensing-and-support-98055)**
  Why: the difference between the free version and the EMS-licensed version. It states that **versions 7.4.4 and 7.4.5 have no free VPN agent** and that you must stay on **7.4.3**: check this before choosing the version installed across the fleet.

- **[Technical Tip: Deploy the FortiClient VPN configuration in unmanaged endpoints](https://community.fortinet.com/forticlient-4/technical-tip-deploy-the-forticlient-vpn-configuration-in-unmanaged-endpoints-190744)**
  Why: **this is the method used by this package**. Fortinet describes exporting the `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels` key on one machine, then importing it on the others. This package only automates these steps with Intune.

### VPN configuration on the FortiGate (to check the tunnel)

- **[SAML-based authentication for FortiClient remote access dialup IPsec VPN clients](https://docs.fortinet.com/document/fortigate/latest/administration-guide/951346/saml-based-authentication-for-forticlient-remote-access-dialup-ipsec-vpn-clients)**
  Why: the reference documentation for IPsec with SAML. It gives the prerequisite behind the Intune rule "FortiClient ≥ 7.2.4": **SAML over IPsec is only supported from FortiClient 7.2.4 onwards, and only with IKEv2**.

- **[Technical Tip: How to configure Microsoft Entra ID SAML with dial-up IPsec VPN](https://community.fortinet.com/t5/FortiGate/Technical-Tip-How-to-configure-Microsoft-Entra-ID-SAML/ta-p/307457)**
  Why: the step-by-step example with **Entra ID** (enterprise application, `ike-saml-server`, group, phase 1). Compare it with the FortiGate config if the connection fails after the deployment.

- **[SSL VPN tunnel mode to IPsec VPN migration (FortiOS 7.6)](https://docs.fortinet.com/document/fortigate/7.6.5/administration-guide/155142)**
  Why: explains why SSL VPN is being dropped (tunnel mode replaced by IPsec in 7.6.3) and links to the full migration guide, including the client side.

- **[Technical Tip: Recommended basic configuration for SSL VPN to IPsec VPN migration with SAML authentication](https://community.fortinet.com/fortigate-3/technical-tip-recommended-basic-configuration-for-ssl-vpn-to-ipsec-vpn-migration-with-saml-authentication-205467)**
  Why: the basic configuration Fortinet recommends for an SSL to IPsec migration with SAML. Useful to check that the FortiGate config follows the recommendations.

### Understanding Intune and Win32 apps (for a beginner)

- **[Win32 app management in Microsoft Intune](https://learn.microsoft.com/intune/app-management/deployment/win32)**
  Why: the overview of "Win32 apps", the app type used here. It explains what they are and what the prerequisites are (devices joined to Entra ID and enrolled in Intune).

- **[Support Tip: flow behind deployment, delivery and processing of a Win32 app](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/develop-deliver-working-win32-app-via-intune)**
  Why: **the best starting point for a beginner**. A diagram shows the full path, from the Intune console to the script running on the device. Microsoft also advises **testing the installation manually before going through Intune** ([step 2](#steps) of this guide).

- **[Intune Management Extension (IME)](https://learn.microsoft.com/intune/device-management/tools/management-extension-windows)**
  Why: the IME is the agent that runs `Install.ps1` and `Detect.ps1` on the device. This page explains when it gets installed, under which service name it appears and how it syncs.

### Creating and configuring the Win32 app ([steps](#steps) 3 and 4)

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

### Checking and troubleshooting on the device

- **[Troubleshoot Win32 app issues](https://learn.microsoft.com/mem/intune/apps/apps-win32-troubleshoot)**
  Why: where the IME logs are (`C:\ProgramData\Microsoft\IntuneManagementExtension\Logs`, the same folder as this script's log) and how to read them with CMTrace.

- **[Troubleshooting Win32 app installations with Intune](https://learn.microsoft.com/troubleshoot/mem/intune/app-management/troubleshoot-win32-app-install)**
  Why: the method to analyze a failed installation from the diagnostic files, with the "Collect diagnostics" button on the app.

- **[Collect diagnostics from an Intune managed device](https://learn.microsoft.com/mem/intune/remote-actions/collect-diagnostics)**
  Why: to retrieve a device's logs **remotely, without disturbing the user**. The `FortiClientVPN-Config.log` log is in the collected folder.

- **[PsExec (Sysinternals)](https://learn.microsoft.com/sysinternals/downloads/psexec)**
  Why: the Microsoft tool used in step 2 to run the script **as the SYSTEM account**, as Intune does. This reproduces the real conditions before the deployment.

### Understanding what the script does (technical lines)

- **[File System Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/file-system-redirector)**
  Why: explains the `sysnative` path in the 2 lines that relaunch the script in 64-bit. This path is only visible to a 32-bit program (like the Intune agent) and gives it access to the real 64-bit PowerShell.

- **[Registry Redirector (WOW64)](https://learn.microsoft.com/windows/win32/winprog64/registry-redirector)**
  Why: explains **why a 32-bit script would write to `WOW6432Node`**, where FortiClient does not read its config. This is the reason for the 64-bit relaunch, `/reg:64` and `Registry64` in the scripts.

- **[reg import](https://learn.microsoft.com/windows-server/administration/windows-commands/reg-import)**
  Why: the command that imports the `.reg`. Use it to check what the `/reg:64` option means (64-bit registry view) and the return codes (0 = success, 1 = failure), which the script tests (code 13).

- **[RegistryKey.OpenBaseKey (.NET)](https://learn.microsoft.com/dotnet/api/microsoft.win32.registrykey.openbasekey)**
  Why: the function used in all three scripts to read and write the registry **in a forced 64-bit view**, whatever mode PowerShell runs in. It is a second safety net on top of the 64-bit relaunch.
