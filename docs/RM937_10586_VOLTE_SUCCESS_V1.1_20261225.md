# Lumia 1520 (RM-937) Win10M 10586.107 v1.1 增量说明（新增中国电信 460-11）

归档日期：2026-12-25
基线文档：[RM937_10586_VOLTE_SUCCESS_V1_20261225.md](./RM937_10586_VOLTE_SUCCESS_V1_20261225.md)

## 一、新增实机验证结果（中国电信 `460-11`）

| 项目 | 结果 | 备注 |
| :--- | :---: | :--- |
| 4G LTE 上网 | ✅ | 非 CDMA 版 RM-937 通过 `mcc="460" mnc="11"` 映射 `ctnet` + `OemConnectionId=9476C91D-608F-47B6-856A-1D90C1BED333` 后恢复正常上网 |
| VoLTE 通话 | ✅ | 实测拨打 `10010` 正常呼通 |
| 本网客服短号 `10000` | ⚠️ | 拨打失败（与联通卡 `460-01` 能打 `10086` 但打不了 `10010` 呈对称现象，疑似两家运营商对本网客服短号在 IMS/VoLTE 侧的特殊响应/路由限制） |

> 原因说明：原厂 `Uicc_Connectivity.xml` 仅含 `mcc="460" mnc="03"`（旧 CDMA `IPv4` / `PAP` 配置），完全缺失 `mcc="460" mnc="11"`。因此在手机 UI 中手动填写 `ctnet` 无法绑定 `OemConnectionId=9476C91D-...`，导致有 VoLTE 通话但无数据网络。

## 二、v3 相对 v2 的精确增量

* **`ProvisionDataCriticalSettings_v3_CU_CT.cab`**（`591,374 B`，`7,472` 文件，SHA-256 `D2E6610FA47B9E5C4D7DDC050E17B3FB5FBA97E0D97B337490F1E0AAE850E602`）
  * 与 `v2`（`3F97223B...`）相比，原有 `7,470` 个文件零改动（已校验联通 `5894/5895/5942/5943` 与 `CellCorePerIMSIIMSIVoLTE_1` 字节一致）。
  * 新增 `Uicc_Connectivity_Connections_5924_ct11.provxml`：
    * `CT Internet_i$(__MVID)@WAP`（`AlwaysOn=1`, `IPType=IPv4v6`, `AuthType=None`, `OemConnectionId=9476C91D-...`, `APN=ctnet`）
    * `CT VoLTE_v$(__MVID)@WAP`（`AlwaysOn=0`, `IPType=IPv4v6`, `AuthType=None`, `OemConnectionId=6F614DA0-...`, `APN=ims`, `ExemptFromDisablePolicy=1`）
    * `CT MMS_m$(__MVID)@WAP`（保留 `460-03` 的 `CTWAP` / `PAP` / `10.0.0.200:80`）
    * `<CMPolicy>`：`IMS-ims-v6` / `IMS-ims-v4` → `CT VoLTE_v@WAP`
  * 新增 `Uicc_Connectivity_ModemConfigurations_5925_ct11.provxml`：
    * `9476C91D` 与 `6F614DA0` 均设 `PCSCF_ADDR_USING_PCO=1`
* **`Uicc_Connectivity_v3_CU_CT.xml`**（`1,783,371 B`，`7,479` 行，SHA-256 `8D24E3E82804D40774A4F5BA83A53BBDA0DD07291FD16CFE570ECC53528C62FE`）
  * 相对原厂 `7,473` 行仅在 `mcc="460" mnc="03"` 块后新增 `6` 行 `mcc="460" mnc="11"`：
    * `Phone/PerSimSettings/$(__IMSI)/Critical` → `5923`
    * `CellCore/PerIMSI/$(__IMSI)/VoLTE` → `CellCorePerIMSIIMSIVoLTE_1`（`IMSServices=7`）
    * `Connections` → `5924_ct11`
    * `ModemConfigurations` → `5925_ct11`
    * `Messaging/PerSimSettings/$(__ICCID)/w4` → `5926`
    * `HotSpot` → `5927`
  * 刻意不复用 `5928`（其内含写死的 `NetConfig="460-3"` 与旧 `NVUpdateVersion="3.15400.1.0"`）。

## 三、中国移动（`460-00` / `460-02` / `460-07`）审计备忘

* 原厂 `Connections_5882/5906/5930` 已包含标准 `CMNET_i$(__MVID)@WAP`（`IPType=IPv4v6`, `AuthType=None`, `OemConnectionId=9476C91D-...`, `APN=cmnet`, `AlwaysOn=1`）。
* 仅缺 `ims` APN、`6F614DA0`、`<CMPolicy>` 及 `VoLTE` 条目（`ModemConfigurations_5883/5907/5931` 仅 `9476C91D` `PCO=0`）。
* 实机搜到移动网但连不上，属 RM-937 国际版基带频段/制式限制，故未做移动补丁。

## 四、部署与回滚脚本

* 部署 v3：`step7_apply_ct11_cab_v3.ps1`
* 回滚至 v2（仅联通）：`step8_rollback_to_v2.ps1`
