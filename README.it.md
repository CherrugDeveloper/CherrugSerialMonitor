# Lemon串口监控

[中文](README.md) | [English](README.en.md) | [Italiano](README.it.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/LemonSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/LemonSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

[![Download LemonSerialMonitor-Setup-x64.exe](https://img.shields.io/badge/download-LemonSerialMonitor--Setup--x64.exe-blue?logo=download)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest/download/LemonSerialMonitor-Setup-x64.exe)

MIT | 商业使用 | Windows x64 | Windows Server 2019/2022/2025/2026 x64 | 串口监控 | COM port monitoring | Serial packet capture | Serial sniffing | Serial communication analysis | CLI | MCP | AI 辅助软硬件调试 | Copyright (c) 2026 qingningmneg | MIT 许可声明

0.1.0 历史基线：physical Windows 11 x64 实机验收

Lemon Serial Monitor (Lemon串口监控) 是一款免费且开源（MIT许可证）的串口监控工具，支持只读模式监控 COM 端口，允许商业使用。适合 COM 端口监控、串口抓包、串口通信分析。支持 Windows Server 2019/2022/2025/2026 x64。

内核级过滤驱动仅复制已完成的读写和控制事件，桌面应用程序不直接打开或占用被监控的 COM 端口；WPF界面、CLI和MCP功能支持手动查看、自动化和AI辅助软硬件调试。

当前版本为 `0.1.5`，发行于 MIT 许可证下。允许个人使用和商业使用（包括营利用途和出售），修改、再分发、授权和出售。分发软件的副本或实质性内容需要保留版权归属 `Copyright (c) 2026 qingningmneg` 以及 MIT 许可声明。本项目为 `qingningmneg` 原项目的 `CherrugDeveloper` 分支。

详见 [0.1.5 版本发布说明](docs/RELEASE_NOTES_0.1.5.zh-CN.md)。

## 3分钟开始监控

1. 打开通常使用串口的软件并正常连接设备
2. 打开 Lemon Serial Monitor 并点击"刷新端口"
3. 选择要监控的端口并输入一个 session 文件名，例如 `board-test.db`
4. 点击"开始"
5. 让原始软件实际发送或读取数据
6. 在**列表**、**转储**、**终端** 之间切换以查看数据
7. 完成后，先点击"停止"，然后按需复制或导出数据

如果列表为空，请先确认点击了"开始"，并确认原始软件在监控启动后正确地读取或写入同一个 COM 端口。监控工具不会主动向设备发送数据。

## 主要功能

- 在不占用 COM 端口的情况下监控一个或多个串口的 Read、Write 和配置/控制事件
- 三种视图模式：**列表**、**转储** 和 **终端**
- 显示时间、进程、端口、方向、操作码、状态、长度、标志、HEX 和文本
- 循环 HEX 和文本搜索； HEX 支持单个字节通配符 `??`
- 多选后可复制为：空格分隔 HEX、紧凑 HEX、文本、C 数组、Python `bytes`、TSV、CSV 或 JSON 格式
- `Ctrl+C` 使用当前选定的复制格式；`Ctrl+Shift+C` 仅复制连续的空格 HEX 数据
- 自动将 session 写入受保护的本地数据库；停止后可导出 CSV、TXT 或 RAW
- 本地 AI 界面支持：状态、端口、开始/暂停/继续/停止、session 列表、分页读取、等待新事件、导出和协议描述
- 提供标准 MCP stdio server。 AI 界面不暴露 HTTP 端口，不接受发送、注入、重放或任意文件访问
- 提供图形化完整卸载，依据受保护的安装记录精确移除软件拥有的文件、服务、驱动、过滤器、证书和数据

## 兼容性目标

- Windows 10 x64
- Windows 11 x64（包括24H2）
- Windows Server 2019 x64（桌面体验 / Server Core）
- Windows Server 2022 x64（桌面体验 / Server Core）
- Windows Server 2025 x64（桌面体验 / Server Core）
- Windows Server 2026 x64（桌面体验 / Server Core）

Server Core不安装 WPF 桌面应用程序。只安装驱动、后端服务、AI/命令行界面和文档。安装器会拒绝 x86、ARM64、未知的 Windows Server 版本以及 secure 启动被启用的环境。

详见 [0.1.5 版本发布说明](docs/RELEASE_NOTES_0.1.5.zh-CN.md)。

## 与传统串口终端/助手的区别

| 项目 | Lemon Serial Monitor | 传统串口终端/助手 |
|------|------|----------------|
| COM 端口关系 | 桌面界面不打开或占有监控的 COM 端口； 内核过滤复制已有的读写活动 | 工具直接打开 COM 端口并参与通信 |
| 数据方向 | 仅读监控，不主动发送、注入或重放数据 | 通常允许主动发送数据 |
| AI 调试 | 受保护的本地 CLI/MCP 接口以分页形式暴露捕获事件，支持 AI 硬件/软件调试 | 本地自动化和分页界面取 dipende dal tool specifico |

## 数据与完整卸载

session 和导出文件默认存储在受保护的 `%ProgramData%` 数据目录。卸载器明explicitamente avvisa:** una disinstallazione completa elimina permanentemente tutte le sessioni, esportazioni, impostazioni, log e stato AI generati da questo software**. Prima della disinstallazione, esportare o eseguire backup di qualsiasi dato da conservare.

Da **Impostazioni → App → App installate**, selezionare **Lemon串口监控** (Lemon Serial Monitor), e scegliere **Disinstalla**. Lo strumento di disinstallazione chiude prima l'applicazione desktop, il client AI e il servizio in background. La pulizia si basa sui registri di installazione protetti e sull'identità esatta degli oggetti; se un'identità non corrisponde, la disinstallazione ferma quella cancellazione anziché indovinare la proprietà. Solo quando il kernel Windows sta ancora utilizzando il driver, una policy di avvio richiede il ripristino o un file resta bloccato dal sistema, la disinstallazione pianifica un riavvio per completare la pulizia e verificare nuovamente gli oggetti rimanenti.

## 从源码编译

仓库已包含经过验证的 DOCX/PDF 手册。从源码编译还需要：Visual Studio 2022、WDK、Spectre 库、.NET SDK、Pester 和 Inno Setup 6.7.3。参见 [构建说明](docs/BUILD.zh-CN.md) 获取构建、签名、测试和 installer 命令。

> **注意**：如果在运行 `Build-Installer.ps1` 时收到 `Actor` 参数提示，这表示异常调用。请参阅 [构建说明](docs/BUILD.zh-CN.md) 中的 **"重要：Actor 参数"** 部分获取解决方案。

## 历史基线

0.1.0 历史基线：physical Windows 11 x64 实机验收

## 安全许可

MIT 许可声明允许商业使用和营利，修改、再分发、授权和出售； 分发软件的副本或实质性内容需要保留版权归属 `Copyright (c) 2026 qingningmneg` 以及 MIT 许可声明。该软件按需提供，无任何显式或隐含担保证；参见 [LICENSE](LICENSE) 查看完整条款。

## 独立实现

本项目的代码、协议、 session 格式、安装流程和界面都是独立实现的。包含来自其他串口软件的二进制文件、图标、商标、私有代码或其他资产。项目由 `CherrugDeveloper` 维护。