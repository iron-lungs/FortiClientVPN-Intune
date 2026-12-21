# Pitfalls: deploying the FortiClient VPN tunnel through Intune

**English** · [Français](PITFALLS.fr.md)

Each point follows the same structure: **the risk**, **the symptom** (what you observe), **how to avoid or check it**.
Points are ranked from most to least likely.

---

## 1. ⚠️ The 32-bit / 64-bit trap

### The risk
A 64-bit Windows has **two views of the registry**:

| Program that writes | Where it actually lands | Does FortiClient (64-bit) see it? |
|---|---|---|
| 64-bit | `HKLM\SOFTWARE\Fortinet\...` | ✅ Yes |
| 32-bit | `HKLM\SOFTWARE\WOW6432Node\Fortinet\...` | ❌ No |

The redirection is **silent**: Windows reports neither an error nor a warning.

**The Intune agent (IME) is a 32-bit program.** By default, it therefore runs PowerShell in 32-bit.

### The symptom
- The script ends successfully and Intune shows "Installed".
- The tunnel does not appear in FortiClient.
- The "manual" test worked, because a PowerShell console opened the normal way is 64-bit.

### What protects this package
1. The 2 `sysnative` lines at the start of the scripts: in 32-bit, the script relaunches itself in 64-bit. The `C:\Windows\sysnative` path only exists for a 32-bit program.
2. `reg import ... /reg:64` forces the 64-bit view for the import.
3. `OpenBaseKey(..., 'Registry64')` forces the 64-bit view for reads and writes in the scripts.

### How to check
Test as **SYSTEM** (the account used by Intune) and in **32-bit PowerShell** (like the IME):
```bat
psexec -s -i C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe -ExecutionPolicy Bypass -File C:\Temp\Package\Install.ps1
```
> The names are misleading: `SysWOW64` contains the **32-bit** programs and `System32` contains the **64-bit** ones.

Then in regedit:
- ✅ the tunnel must appear under `HKLM\SOFTWARE\Fortinet\FortiClient\IPSec\Tunnels\`
- ❌ it must **not** appear under `HKLM\SOFTWARE\WOW6432Node\Fortinet\...`

To find out which mode a console runs in: `[Environment]::Is64BitProcess` (`True` = 64-bit).

### Why also test as SYSTEM
The SYSTEM account has neither your profile, nor your network drives, nor your environment variables (its temporary folder is `C:\Windows\Temp`). A script that works in your admin console can fail under SYSTEM.

---

## 2. The exported PSK does not work on another machine

**The risk**: in the registry, the pre-shared key (PSK) is encrypted. According to feedback from the Fortinet community, this encryption might depend on the machine. Other admins say the export works as is.
**The symptom**: on a machine other than the reference machine, the tunnel appears in FortiClient but the connection fails (the IKE phase does not come up). The FortiGate log shows a phase 1 authentication failure.
**How to check**: test the SAML connection on **2 or 3 machines other than** the reference machine before any wide deployment. If it fails, another method is needed (XML import with the PSK in clear text), to be prepared separately.

---

## 3. Different parameters across the 3 scripts

**The risk**: `$TunnelName` and `$ConfigVersion` must have **the same value** in `Install.ps1`, `Uninstall.ps1` and `Detect.ps1`.
**The symptom**: the installation succeeds, but Intune shows a failure such as "the application was not detected after installation completed successfully" (usually code `0x87D1041C`). As the app stays "not detected", Intune reinstalls it at every cycle.
**How to avoid it**: after every change, review the three headers side by side. Run `Detect.ps1` on the test machine: it must print a line of text.

---

## 4. The .reg file edited or re-saved in another encoding

**The risk**: regedit exports in **UTF-16** (header `Windows Registry Editor Version 5.00`). If you open the file in an editor and re-save it as UTF-8, the import may fail or misread the values.
**The symptom**: the script returns code 13 (`reg import` failed), or the tunnel is created with unreadable values.
**How to avoid it**: do not edit the `.reg`. If you need to read it, use an editor that keeps the original encoding, or redo the export from regedit.

---

## 5. Test account data in the export

**The risk**: if the tunnel on the reference machine was used with your test account, the export may contain values specific to that account (remembered user name, "save" options).
**The symptom**: every user sees the test account name pre-filled.
**How to avoid it**: before the export, **untick any credential saving** in the profile. After the export, go through the `.reg` and check that it contains no user name or email address.

---

## 6. Different FortiClient versions across the fleet

**The risk**: the format of the tunnel key may change from one FortiClient version to another. An export made on 7.4.3 is not necessarily read the same way by a 7.2.x.
**The symptom**: the tunnel is present but incomplete or misinterpreted, on some machines only.
**How to avoid it**: list the versions present across the fleet (Intune discovered apps inventory). Make the export from the most common version and test one machine of each version. As a reminder: SAML over IPsec requires at least 7.2.4 (requirement rule), and the latest free version is 7.4.3.

---

## 7. FortiClient console open during the import

**The risk**: not confirmed, but some applications rewrite their in-memory configuration when they close, which would overwrite the import.
**The symptom**: the tunnel appears, then disappears or reverts to the old state after FortiClient is closed or reopened.
**How to check**: on the test machine, run the installation **with the console open**, then close and reopen FortiClient and check that the tunnel is still there. In any case, users may need to reopen the console to see the new tunnel.

---

## 8. Endpoint security: EDR, AppLocker, WDAC

**The risk**:
- **PsExec** (used for the SYSTEM test) is often detected or blocked by EDRs, Sophos included, because attackers use it too.
- On a hardened machine (AppLocker or WDAC), PowerShell may switch to **Constrained Language Mode**. The scripts' .NET calls (`[Microsoft.Win32.RegistryKey]::OpenBaseKey`) may then be blocked.
- An EDR may also flag a PowerShell script that modifies the registry as SYSTEM.

**The symptom**: PsExec blocked or quarantined, the script failing with a constrained language error, or an alert on the EDR side.
**How to avoid it**: warn the security team or the SOC before the test. If needed, plan a temporary exclusion for PsExec on the test machine. Check with the client whether AppLocker or WDAC is active.

---

## 9. Intune application delay

**The risk**: the Intune agent checks for new Win32 apps roughly **every hour**, or when the service or the machine restarts. The machine must be powered on and connected.
**The symptom**: "nothing happens" right after the assignment.
**How to avoid it**: allow for a delay, it is not a failure. To speed things up on a pilot machine, restart it or restart the `IntuneManagementExtension` service. The "Sync" button does not always trigger the IME.

---

## 10. "Uninstall" assignment made by mistake

**The risk**: `Uninstall.ps1` deletes the tunnel. An "Uninstall" assignment on the wrong group **cuts VPN access** for the users concerned.
**The symptom**: the tunnel disappears from FortiClient on a whole group of machines.
**How to avoid it**: assign only to dedicated **device groups** (pilot, then production). Use "Uninstall" only for a deliberate rollback.

---

## 11. Change on the FortiGate side (PSK, address, ports)

**The risk**: the deployed config is a snapshot of the tunnel at export time. If the PSK, the gateway address or the IKE settings change on the FortiGate, the machines do not follow.
**The symptom**: failed connections across the whole fleet after a FortiGate change.
**How to avoid it**: for any change on the FortiGate side, redo the export, move to `ConfigVersion` 1.1 and publish a new version of the app ("Changing the config later" procedure in the README).

---

## 12. Old SSL profile path not verified

**The risk**: the `HKLM\SOFTWARE\Fortinet\FortiClient\Sslvpn\Tunnels\` path used to delete the old profile has not been verified on your FortiClient version.
**The symptom**: the old SSL profile remains visible in FortiClient. This is harmless: if the path is wrong, the script deletes nothing.
**How to check**: in regedit on the reference machine, find where the SSL profile actually is and fix the path in `Install.ps1` if needed.
