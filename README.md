# Lumia 1520 (RM-937) 移动 + 联通 + 电信 三网 4G VoLTE 复现包（v1.3）

**简体中文** | **[English](README_EN.md)** | **[📺 B 站实机演示与部署视频 (BV16w2nzsEgB)](https://www.bilibili.com/video/BV16w2nzsEgB/)**

> **全网首发：mdl0412** ｜ **永久免费开源，严禁任何形式倒卖或收费打包！**
>
> 适用机型：**Nokia Lumia 1520（`RM-937`，高通 MSM8974，原厂基带 `MPSS.DI.2.0.1.c1.10-00039-M8974`）**  
> 本方案在**不刷改基带分区**的前提下，为退网后的 Lumia 1520 恢复 **中国移动 (`460-00`)**、**中国联通 (`460-01`)** 与 **中国电信 (`460-11`)** 三网 4G VoLTE 通话、4G 数据上网与短信收发。

---

## 实机已验证系统版本（Win10M 全系通吃）

| 系统版本 | 内部版本号 | 验证固件 / 升级路径 | 验证结果 |
|---|---|---|---|
| **Win10M 1511 (TH2)** | `10586.107` | 英版 `000-GB` (`10952`) 直接部署 | ✅ 移动 / 联通 / 电信 三网 4G VoLTE + 上网 + 短信 |
| **Win10M 1607 (RS1)** | `14393.1066` | 港版 `000-HK` (`10951`) 直接部署 | ✅ 移动 / 联通 / 电信 三网 4G VoLTE + 上网 + 短信 |
| **Win10M 1703 (RS2)** | `15063.297` | `14393` 部署后直接升级 | ✅ 无需重跑脚本，无缝保留 VoLTE |
| **Win10M 1709 (FCU)** | `15254` | `1703` 直接升级 | ✅ 开机直接可拨打 4G VoLTE |

> ✅ **Lumia 930（`RM-1087`）实机验证更新**：感谢 B 站 **`@橘子酱ミカン`** 实测确认 **Lumia 930 同样可用**！关键前提是底包需为 **Lumia Denim**（若从早期 Cyan 底包升上来，需用 `RM-1087` Denim 版 `qcmbb8974.sys` + `Nokia.BASE.Variant.MainOS.cat` 与 Denim 版 `qcdiaglogging8974.dll` 修复 `msg_sprintf`，使 `PCSCF_ADDR_USING_PCO` 生效、`volte.provxml` 从 `0x86000008` 变为 `LastResult=0`）。操作前仍请先阅读 [docs/LUMIA_930_REFERENCE.md](docs/LUMIA_930_REFERENCE.md) 并做好备份！

---

## 一、v1.3 核心特性

1. **单步合一（`01_install_volte.ps1`）**：将早期的 `NVI_118`（34 项 IMS 域开关）与 `NVI_120`（`/pdp_profiles/profile2 = ims`）合并为 **`NVI_121_COMBINED`（369 项，版本号 `121`）**，仅需进入一次大容量模式、运行 1 个脚本即可完成全部部署。
2. **原生兼容 `10586` 与 `14393+`**：`Uicc_Connectivity_v4_CU_CT_10586_14393.xml` 将 `0.provxml`（`CellUX`）与 `1.provxml`（`CspIms -> IMSServices=7`）显式挂载在 `460-01`（`China Unicom NET`）与 `460-11`（`China Telecom Internet`）下，解决 `14393` 切卡后不触发全局 `anymccmnc` 配置的问题。
3. **自动识别地区固件目录**：自动匹配 `MultiVariant\<数字>`（如英版 `10952`、港版 `10951` 等），无需手动修改脚本路径。
4. **全量自动备份 + 一键回滚**：安装前自动备份原机 `SYSTEM`、`SOFTWARE`、`CAB`、`XML` 与 `NVI` 到 `my_phone_backup_<时间戳>\`，随时可运行 `99_rollback.ps1` 一键恢复原厂状态。

---

## 二、实测功能与已知边界

| 运营商 | 4G 上网 | IMS 注册 | 4G VoLTE 通话 | 短信收发 | 重启自动重注 | 已知边界 |
|---|:---:|:---:|:---:|:---:|:---:|---|
| **中国联通 (`460-01`)** | ✅ (`3gnet`) | ✅ | ✅ (`10086` / 普通号 / DTMF) | ✅ | ✅ | 拨打本网 `10010` 接通前被对端以 `0x0019` 释放 |
| **中国电信 (`460-11`)** | ✅ (`ctnet`) | ✅ | ✅ (`10086` / `10010` / 普通号) | ✅ | ✅ | 拨打本网 `10000` 接通前被对端以 `0x0019` 释放 |
| **中国移动 (`460-00`)** | ✅ (`cmnet`) | ✅ | ✅ (`10086` / 普通号，实测可用) | ✅ | ✅ | 国际版频段视当地移动 FDD 覆盖情况而定 |

### `10586` 与 `14393+` 的界面差异
- **`10586`（1511）**：`SIM 卡设置` 中同时显示 **“增强型 4G LTE 服务”手动开关** 与 **“IMS 已注册”**。
- **`14393` / `1703` / `1709`**：`SIM 卡设置` 中可能隐藏手动开关，但会直接显示 **“IMS 已注册”**（VoLTE 语音与短信默认启用），通话、上网、短信体验与 `10586` 完全一致。

---

## 三、部署步骤（单步安装）

### 前置准备
1. 电脑安装 **Windows Phone Internals（WPinternals）**，准备好对应机型的 FFU 与紧急文件，完成 Bootloader 解锁。
2. **底包要求**：请确保手机底包为 **Lumia Denim 或以上**（若由早期 Lumia Cyan 底包直接升上来的 Win10M，其老版 `qcmbb8974.sys` 不支持 `PCSCF_ADDR_USING_PCO` 且 `qcdiaglogging8974.dll` 缺少 `msg_sprintf`，请先刷入 Denim 底包再部署）。
3. 前往右侧 **[Releases](../../releases)** 下载最新打包好的 `RM937_Win10M_CU_CT_VoLTE_ShareKit_v1.3_20261228.zip`，解压到**纯英文路径**（如 `D:\RM937_VoLTE_v1.3\`）。

### 安装流程
1. 使用 WPinternals 让 Lumia 1520 进入 **Mass Storage（大容量模式）**，确认电脑识别到手机 `MainOS` 盘符（默认 `F:`；若为其他盘符，运行脚本时附带 `-Drive X:`）。
2. 在电脑上**以管理员身份**打开 PowerShell，进入解压目录下的 `scripts\`，执行：
   ```powershell
   powershell -ExecutionPolicy Bypass -File ".\01_install_volte.ps1"
   ```
   脚本将自动完成原机备份、写入 3 个小米 4 官方签名 IMS DLL 与 `.cat` 证书、注册 `IMSDATAsvc` / `IMSQMIsvc` / `RTPSvc` 与 `CellUX` 键、部署双网 `CAB v3 + XML v4` 与 `NVI_121_COMBINED`，并对所有文件执行 SHA-256 校验。
3. **务必在电脑右下角「安全弹出 `F:`」后再拔线开机**，防止离线修改的注册表配置单元损坏。
4. **完成两次开机**：
   - 首次开机后等待约 **30 秒**，让基带完成 `NVI_121` 写入（若系统弹出“运营商设置已更新，需要重启”，直接点击重启）；
   - 即使未弹出提示，也请**手动再重启一次手机**，确保 `IMS` 与 `RTPSvc` 完成完整握手。
5. 开机后进入 `设置 → 网络和无线 → 手机网络和 SIM 卡 → SIM 卡设置`：
   - 确认已显示 **IMS 已注册**；
   - 若 `14393+` 首次尚未触发，将「手机网络连接配置文件」切换一次再切回 **`China Unicom NET`** 或 **`China Telecom Internet`**，重启一次即可；
   - 拨打 `10086` 或其他手机号测试，通话期间左上角保持 **4G**。

---

## 四、一键回滚与常见问题

- **一键回滚**：进入大容量模式 `F:`，管理员运行：
  ```powershell
  powershell -ExecutionPolicy Bypass -File ".\99_rollback.ps1"
  ```
- **已显示 IMS 已注册，但拨号卡住或提示无法连接**：
  - 首次写入 `NVI_121` 后务必再重启一次；
  - 若此前反复混刷过不同版本的 `CAB` / `XML`，可先用 `my_phone_backup_*` 中的原厂 `SOFTWARE` 恢复后再重跑本脚本。
- **装完后继续升级 `1703 / 1709` 报错 `0x80091007`**：
  - 这是 Bootloader 解锁改动 `EFIESP` 分区引起的增量更新校验失败（与 VoLTE 文件无关）。在 WPinternals 中点击 **Restore bootloader（回锁）** 即可顺利升级，升级完成后 VoLTE 依然正常保留。
- **排障建议**：如果操作过程中遇到报错，可以将本目录和报错截图直接发给 AI 协助核对盘符与日志。

---

## 五、仓库目录结构

- `System32/`：3 个小米 4 LTE Win10M 10586 官方核心语音 IMS DLL（`qcImsDataDaemon8974.dll`、`qcImsQMIDaemon8974.dll`、`qcimsRTPSvc8974.dll`）
- `CatRoot/`：对应的 3 个微软官方签名 `.cat` 目录文件
- `ADC_Microsoft/`：双网 `ProvisionDataCriticalSettings_v3_CU_CT.cab` + 兼容 `10586/14393+` 的 `Uicc_Connectivity_v4_CU_CT_10586_14393.xml`
- `NVI_121_COMBINED/`：合入 34 项 IMS/域开关 + `profile2=ims` 的合并版 NVI（版本号 `121`，保留原厂全部射频校准）
- `scripts/`：`01_install_volte.ps1`（单步安装）与 `99_rollback.ps1`（一键回滚）
- `docs/`：Lumia 930 适配参考文档与技术记录
- `SHA256_MANIFEST.txt`：全部发布文件的 SHA-256 校验清单

---

## 六、致谢

- **Baka632**：感谢 Lumia 950 XL 联通 VoLTE 视频教程，以及 Lumia 830 VoLTE 方案与思路启发；
- **B 站 `@橘子酱ミカン`**：感谢热心实测并验证 **中国移动（`460-00`）IMS 4G VoLTE（含 `10086`）与 4G 上网正常**，并进一步实机验证 **Lumia 930（`RM-1087`）同样可成功开启 4G VoLTE**；
- **微软官方小米 4 LTE Win10M (10586) 移植固件**：提供了微软官方签名的 MSM8974 核心语音 IMS 组件；
- **Windows Phone Internals**：感谢 Heathcliff74 开源的解锁与大容量模式工具；
- **Gemini Neon、Gemini Carbon & GPT 6.3 Astra**：全程深度协作完成日志拆解、静态分析、Cyan→Denim `PCSCF_ADDR_USING_PCO` / `msg_sprintf` 机理定位、配置构建与实机排障；
- 感谢所有仍在折腾和热爱 Windows Phone 的老玩家们。

---

## 七、开源协议与免责声明

- 本仓库中的自研脚本与说明文档采用 **[MIT License](LICENSE)** 开源，永久免费分享，**严禁任何形式倒卖或收费打包**。
- 涉及的微软、高通、诺基亚原厂签名组件（`.dll` / `.cat` 及原厂配置底包）版权归各自原权利人所有，仅用于个人非商用老旧硬件兼容与功能恢复研究。
- 刷机与修改系统分区存在一定风险，请务必在操作前完整备份并按步骤安全弹出盘符；使用者需自行承担操作风险。

---

## 八、请作者喝杯咖啡（完全自愿）

本项目与工具包**永久完全免费开源，严禁任何形式倒卖**。从底层日志拆解、反汇编排查到 10586～1709 四代系统实机全部跑通，前前后后确实烧了不少 AI Token。如果这份工具帮你的 Lumia 1520 在退网之后重新打通了电话，欢迎随缘请作者喝杯咖啡（回点 Token 血），支持后续继续折腾老 Lumia 机型：

<p align="center">
  <img src="assets/sponsor_wechat.jpg" width="220" alt="微信赞赏" />
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="assets/sponsor_alipay.jpg" width="220" alt="支付宝赞赏" />
</p>
