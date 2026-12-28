# Lumia 1520 (RM-937) 4G VoLTE Kit for China Mobile, China Unicom & China Telecom (v1.3)

**[简体中文](README.md)** | **English** | **[📺 Demo & Tutorial Video on Bilibili (BV16w2nzsEgB)](https://www.bilibili.com/video/BV16w2nzsEgB/)**

> **Author: mdl0412** | **100% Free & Open Source — Strictly No Reselling!**
>
> Target Device: **Nokia Lumia 1520 (`RM-937`, Qualcomm MSM8974, stock modem `MPSS.DI.2.0.1.c1.10-00039-M8974`)**  
> Enables **China Mobile (`460-00`)**, **China Unicom (`460-01`)**, and **China Telecom (`460-11`)** tri-carrier 4G VoLTE calling, 4G LTE data, and SMS on stock baseband without flashing modified modem partitions.

---

## Verified Windows 10 Mobile Builds (All 4 Generations Supported)

| OS Version | Build | Tested Firmware / Upgrade Path | Result |
|---|---|---|---|
| **Win10M 1511 (TH2)** | `10586.107` | `000-GB` (`10952`) direct install | ✅ CMCC / Unicom / Telecom 4G VoLTE + Data + SMS |
| **Win10M 1607 (RS1)** | `14393.1066` | `000-HK` (`10951`) direct install | ✅ CMCC / Unicom / Telecom 4G VoLTE + Data + SMS |
| **Win10M 1703 (RS2)** | `15063.297` | Upgraded from `14393` | ✅ Survives OS upgrade seamlessly |
| **Win10M 1709 (FCU)** | `15254` | Upgraded from `1703` | ✅ Works out of the box on boot |

> ✅ **Lumia 930 (`RM-1087`) Update**: Verified working on real hardware by Bilibili **`@橘子酱ミカン`**! Ensure your device is on **Lumia Denim** base firmware (if upgraded from legacy Cyan, replace `qcmbb8974.sys` + `Nokia.BASE.Variant.MainOS.cat` and `qcdiaglogging8974.dll` with `RM-1087` Denim versions to fix `msg_sprintf` and enable `PCSCF_ADDR_USING_PCO`, clearing `0x86000008` in `volte.provxml`). Please still read [docs/LUMIA_930_REFERENCE.md](docs/LUMIA_930_REFERENCE.md) and back up first.

---

## How It Works (Technical Highlights)

1. **Microsoft-Signed MSM8974 Voice IMS Stack**: Extracts the 3 core voice IMS DLLs (`qcImsDataDaemon8974.dll`, `qcImsQMIDaemon8974.dll`, `qcimsRTPSvc8974.dll`) and their `.cat` catalogs from Microsoft's official Xiaomi Mi 4 LTE Win10M (`10586`) port. On `14393+`, the system's native `CmOemUtil.dll` bridges `ActivateCellularConnection` directly to `WwanSvc`, allowing the `10586` IMS services to run cleanly up through `1709`.
2. **Dual-Carrier ADC (`CAB v3` + `Uicc_Connectivity v4`)**: Adds missing IMS APN / routing rules for China Unicom (`460-01`) and creates the `460-11` China Telecom profile, explicitly attaching `0.provxml` (`CellUX`) and `1.provxml` (`CspIms -> IMSServices=7`) under both carriers so `14393+` reliably activates IMS.
3. **2-Byte Blank `profile2` Slot (`NVI_121_COMBINED`)**: Combines 34 IMS/domain switches with a blank `/pdp_profiles/profile2` placeholder derived from the stock `RM-937` `profile1` (2 bytes changed) while preserving all factory RF calibration items. On boot, the OS populates `profile2` with `ims` automatically.

---

## Single-Step Installation (`v1.3`)

1. Unlock Bootloader via **Windows Phone Internals (WPinternals)** and boot into **Mass Storage Mode** (default drive `F:`).
2. Download `RM937_Win10M_CU_CT_VoLTE_ShareKit_v1.3_20261228.zip` from **[Releases](../../releases)** and extract it to an ASCII-only path (e.g. `D:\RM937_VoLTE_v1.3\`).
3. Open **Administrator PowerShell**, `cd` into `scripts\`, and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File ".\01_install_volte.ps1"
   ```
   *(Pass `-Drive X:` if your phone's MainOS partition is not `F:`.)*
4. **Safely eject `F:`** from the Windows system tray before unplugging.
5. **Two boots**: Wait ~30 seconds after the first boot for the modem to apply `NVI_121` (accept any carrier reboot prompt), then reboot once more so IMS and `RTPSvc` complete handshake cleanly.
6. Check `Settings → Network & wireless → Cellular & SIM → SIM settings` for **IMS Registered** (`IMS 已注册`), then place a test call.

### Rollback & Upgrade Notes
- **One-click rollback**: Boot into Mass Storage Mode and run `.\99_rollback.ps1` as Administrator.
- **Error `0x80091007` when upgrading to `1703` / `1709`**: Caused by unlocked Bootloader modifying `EFIESP` (unrelated to VoLTE). Use **Restore bootloader** in WPinternals before upgrading; VoLTE remains intact after the update.
- **Known limitation**: Calls to same-carrier hotline `10010` (Unicom) / `10000` (Telecom) are released by the remote peer (`0x0019`) before answer; cross-carrier hotlines (`10086`), normal phone numbers, DTMF, 4G data, and SMS all work normally.

---

## Credits & License

- **Baka632** (Lumia 950 XL VoLTE guide & Lumia 830 VoLTE inspiration), **Bilibili `@橘子酱ミカン`** (real-device verification of China Mobile `460-00` IMS 4G VoLTE + `10086` + LTE data, AND real-device verification of **Lumia 930** VoLTE), **Microsoft Mi 4 LTE Win10M (10586)** official port, **Heathcliff74 (WPinternals)**, **Gemini Neon**, **Gemini Carbon** (Cyan→Denim `qcmbb8974.sys` `PCSCF_ADDR_USING_PCO` & `msg_sprintf` root-cause analysis), and **GPT 6.3 Astra**.
- Original scripts and documentation are licensed under **[MIT License](LICENSE)**. Original OEM signed binaries remain the property of their respective copyright holders and are referenced strictly for non-commercial hardware preservation.
