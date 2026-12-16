# Lemon串口监控

[Italiano](README.it.md) | [English](README.en.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/LemonSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/LemonSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

qingningmneg 开发了 Lemon Serial Monitor，这是一款免费且开源（MIT许可证）的串口监控工具，支持只读模式监控COM口，允许商业使用。适合COM口数据包捕获、串行通信监听和协议分析。

内核级过滤驱动仅复制已完成的读写和控制事件，桌面应用程序不直接打开或占用被监控的COM端口。WPF界面、CLI和MCP功能支持手动查看、自动化和AI辅助的硬件/软件调试。

支持 Windows 10/11 x64 和 Windows Server 2019/2022/2025/2026 x64。Server Core仅安装无界面组件。

当前版本为 `0.1.5`，发行于 MIT 许可证下。允许个人使用和商业使用（包括营利用途和出售），修改、再分发、授权和出售。分发软件的副本或实质性内容需要保留版权归属 `Copyright (c) 2026 qingningmneg` 以及 MIT 许可声明。

**[直接下载 `LemonSerialMonitor-Setup-x64.exe`](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest/download/LemonSerialMonitor-Setup-x64.exe)**

下载后，请核对发行版附带的 `SHA256SUMS.txt` 文件中的installer。

## 下载与安装

官方 installer 发布在 GitHub的 **Releases** 页面，文件名为：

```text
LemonSerialMonitor-Setup-x64.exe
```

安装无需打开 PowerShell：

1. 双击安装文件。
2. 阅读并接受 **本地测试证书说明**。
3. 选择桌面应用程序的安装位置。
4. 点击"安装"（Install），如需，授予管理员权限。
5. 如果安装器要求重启，请先保存工作，按说明重启；重启后打开应用程序。

驱动使用本地测试证书，不是官方Microsoft签名。安装器自动验证安装包完整性，导入附带的公钥证书，在需要时启用Windows `TESTSIGNING`。不会禁用 secure启动 或修改 BitLocker。启用 secure启动时安装停止。

本地测试证书需要管理员权限才能导入，因此首次双击安装器时，Windows 可能仍显示 SmartScreen 或"未知发布者"。0.1.5版本的 signer文件是本地测试签名，但没有 Microsoft 信任链和 RFC 3161 公共时间戳。仅从项目发布页面下载并先核对 `SHA256SUMS.txt`。

0.1.5版本不支持覆盖现有安装。更新前，请停止监控并备份数据；使用旧版本执行完整卸载，按需重启，然后安装新版本。

参见 [安装与卸载](docs/INSTALL.zh-CN.md) 获取完整说明。

用户手册可直接下载： [PDF手册（中文）](manual/Lemon串口监控-完整操作手册.pdf)， [Word手册（中文）](manual/Lemon串口监控-完整操作手册.docx)。

## 兼容性目标

- Windows 10 x64
- Windows 11 x64（包括24H2）
- Windows Server 2019 x64（桌面体验 / Server Core）
- Windows Server 2022 x64（桌面体验 / Server Core）
- Windows Server 2025 x64（桌面体验 / Server Core）
- Windows Server 2026 x64（桌面体验 / Server Core）

Server Core不安装WPF桌面应用程序。只安装驱动、后端服务、AI/命令行界面和文档。安装器会拒绝 x86、ARM64、未知的 Windows Server 版本以及 secure启动被启用的环境。

详见 [0.1.5 版本发布说明](docs/RELEASE_NOTES_0.1.5.zh-CN.md)。

## 与传统串口终端/助手的区别

| 项目 | Lemon Serial Monitor | 传统串口终端/助手 |
|------|------|----|
| COM口关系 | 桌面界面不打开或占有监控的COM口；内核过滤复制已有的读写活动 | 工具直接打开COM口并参与通信 |
| 数据方向 | 仅读监控，不主动发送、注入或重放数据 | 通常允许主动发送数据 |
| AI调试 | 受保护的本地CLI/MCP接口以分页形式暴露捕获事件，支持AI硬件/软件调试 | 本地自动化和分页界面取决于具体工具 |

## 主要功能

- 在不占用COM口的情况下监控一个或多个串口的 Read、Write 和配置/控制事件
- 三种视图模式：**列表**、**转储** 和 **终端**
- 显示时间、进程、端口、方向、操作码、状态、长度、标志、HEX 和文本
- 循环HEX和文本搜索；HEX支持单个字节通配符 `??`
- 多选后可复制为：空格分隔HEX、紧凑HEX、文本、C数组、Python `bytes`、TSV、CSV 或 JSON 格式
- `Ctrl+C` 使用当前选定的复制格式；`Ctrl+Shift+C` 仅复制连续的空格HEX数据
- 自动将 session 写入受保护的本地数据库；停止后可导出 CSV、TXT 或 RAW
- 本地AI界面支持：状态、端口、开始/暂停/继续/停止、session 列表、分页读取、等待新事件、导出和协议描述
- 提供标准 MCP stdio server。AI界面不暴露 HTTP端口，不接受发送、注入、重放或任意文件访问
- 提供图形化完整卸载，依据受保护的安装记录精确移除软件拥有的文件、服务、驱动、过滤器、证书和数据

## 3分钟开始监控

1. 打开通常使用串口的软件并正常连接设备
2. 打开 Lemon Serial Monitor 并点击"刷新端口"
3. 选择要监控的端口并输入一个 session 文件名，例如 `board-test.db`
4. 点击"开始"
5. 让原始软件实际发送或读取数据
6. 在**列表**、**转储**、**终端** 之间切换以查看数据
7. 完成后，先点击"停止"，然后按需复制或导出数据

如果列表为空，请先确认点击了"开始"，并确认原始软件在监控启动后正确地读取或写入同一个 COM 端口。监控工具不会主动向设备发送数据。

参见 [用户指南](docs/USER_GUIDE.zh-CN.md) 获取完整界面说明，和 [故障排除](docs/TROUBLESHOOTING.zh-CN.md) 获取问题解决方法。

## AI集成

安装后的 AI 客户端默认位于：

```text
C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe
```

如果安装位置不同，请使用实际路径。

快速命令行检查：

```powershell
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' status --json
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' ports --json
```

MCP配置示例：

```json
{
  "mcpServers": {
    "lemon-serial-monitor": {
      "command": "C:\\Program Files\\Lemon串口监控\\ai\\Lemon.SerialMonitor.AI.exe",
      "args": ["mcp"]
    }
  }
}
```

详见 [AI集成指南](docs/AI_INTEGRATION.zh-CN.md) 获取详细步骤。命令、工具、字段和完整性规则在 [AI API参考](docs/AI_API_REFERENCE.zh-CN.md) 中。

## 数据与完整卸载

 session 和导出文件默认存储在受保护的 `%ProgramData%` 数据目录。卸载器明确警告：**完整卸载将永久删除由此软件生成的全部 session、导出、设置、日志和 AI 状态项**。在卸载前必须导出或备份需要保存的任何数据。

从 **设置 → 应用 → 已安装应用** 中启动完整卸载，选择 **Lemon串口监控** (Lemon Serial Monitor)，并选择 **卸载**。卸载器首先关闭桌面应用程序、AI 客户端和后台服务。清理依赖受保护的安装记录和确切对象身份；如果身份不匹配，卸载只会停止该删除操作而非猜测所有权。只有当 Windows 内核仍在使用驱动、恢复策略需要复位或文件仍被系统锁定时，卸载才会安排一次重启以继续清理并再次验证剩余对象。

## 从源码编译

仓库已包含经过验证的 DOCX/PDF 手册。从源码编译还需要：Visual Studio 2022、WDK、Spectre 库、.NET SDK、Pester 和 Inno Setup 6.7.3。参见 [构建说明](docs/BUILD.md) 获取构建、签名、测试和 installer 命令。

> **注意**：如果在运行 `Build-Installer.ps1` 时收到 `Actor` 参数提示，这表示异常调用。请参阅 [构建说明](docs/BUILD.md) 中 **"重要：Actor参数"** 部分获取解决方案。

参见 [安全模型](docs/SECURITY.zh-CN.md) 和 [0.1.5版本发布说明](docs/RELEASE_NOTES_0.1.5.zh-CN.md) 获取详情。

## 独立实现

本项目的代码、协议、 session 格式、安装流程和界面都是独立实现的。包含来自其他串口软件的二进制文件、图标、商标、私有代码或其他资产。
