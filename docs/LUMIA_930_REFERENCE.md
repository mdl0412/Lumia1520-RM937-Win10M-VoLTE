# Lumia 930（RM-1045 / RM-1087）适配参考说明（v1.3）

> ⚠️ **重要声明**：本复现包（`v1.3`）**仅在 Lumia 1520（`RM-937`，Win10M `10586.107` 英版 `000-GB` 与 `14393.1066` 港版 `000-HK`）上实机验证通过，未在 Lumia 930 上测试！**
> 请勿直接照刷本包脚本！建议将本包连同你自己 930 的原始备份一起交给 AI 对照分析后再动手。

---

## 一、大概率与 RM-937 相通的部分
Lumia 930 与 Lumia 1520 同属 **高通 MSM8974** 平台，且在 Win10M `10586` 与 `14393.1066` 上底层架构高度一致：
1. **3 个核心语音 IMS DLL**（来自微软小米 4 Win10M 10586 官方镜像）：
   - `qcImsDataDaemon8974.dll`、`qcImsQMIDaemon8974.dll`、`qcimsRTPSvc8974.dll` + 3 个微软官方签名 `.cat`
   - 实测在 `14393.1066` 上 `CmOemUtil.dll` 仍完整兼容 `WwanSvc`，3 个服务可直接 `RUNNING`。
2. **注册表服务与开关结构**：
   - `SYSTEM\ControlSet001\Services\` 注册 `IMSDATAsvc`、`IMSQMIsvc`、`RTPSvc`（`svchost.exe -k IhvSvcGrp`、`LocalSystem`、`Start=2`）
   - `SOFTWARE\Microsoft\Windows NT\CurrentVersion\Svchost\IhvSvcGrp` 追加上述 3 项
   - `CellUX` 打开 `ShowVoLTEToggle` / `SwitchIMS` / `SwitchSMSOverIMS` / `SwitchVoiceOverIMS`
3. **`ADC` 配置逻辑（通吃 `10586` 与 `14393`）**：
   - `IMSServices = 7`，并且在 `Uicc_Connectivity.xml` 中将 `0.provxml` / `1.provxml` **显式挂载到 `460-01` 和 `460-11` 下**（防止 `14393` 跳过全局 `anymccmnc`）
   - 联通 `460-01/09` + 电信 `460-11`：`ims` APN（`6F614DA0-...`）+ `<CMPolicy>` + `PCSCF_ADDR_USING_PCO = 1`
4. **单步合并 NVI 思路（`NVI_121_COMBINED`）**：
   - 将 34 项 IMS 开关与 `profile2` 占位槽合进同一个更高版本号的 `.nvi` 文件，一次写入即可生效（切忌覆盖 930 自己的射频校准 NV！）。

---

## 二、930 玩家动手前**必须自己核对**的 5 个差异

1. **`MultiVariant\` 数字目录编号**
   - `v1.3` 脚本虽支持自动识别数字目录，但 930 的 `NVI` 内容**绝不能直接照抄 1520 的 `NVI_121_COMBINED`**（两者射频/频段校准不同）。
2. **用 `THOR2` 先只读检查 930 的 `profile1` 和 `profile2`**
   - 若 `profile2` 已存在：先备份检查，不要盲目覆盖；
   - 若 `profile2` 不存在（`50004`）：基于 **930 自己的 `profile1`** 仅改 2 字节（`off 9: '1'->'2'`、`off 35: 1->2`）造空白槽。
3. **基带 `NVI` 版本号（`NV 6853` / `NV 6854`）与 RF 隔离**
   - 新 `.nvi` 版本号必须高于 930 当前版本，且**只以 930 原厂 NVI 为基底增量合入 34 项 IMS 开关**。
4. **以 930 自己的 `ProvisionDataCriticalSettings.cab` 和 `Uicc_Connectivity.xml` 为基底**
   - 对照本包 `v3/v4` 差异做运营商增量合入，再重新打包。
5. **系统版本差异（`10586` vs `14393`）**
   - `14393.1066` 上 `SIM 卡设置` 可能不显示“增强型 4G LTE 服务”手动开关，直接看是否出现 **IMS 已注册** 即可。

---

**全网首发：mdl0412**｜完全免费分享，严禁倒卖。
致谢：**Baka632**（950 XL 视频与 830 成功包及思路）、微软小米 4 Win10M (10586) 移植组件、**Gemini Neon** & **GPT 6.3 Astra**。
