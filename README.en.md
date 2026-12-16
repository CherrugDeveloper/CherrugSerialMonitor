# Lemon Serial Monitor

[English](README.md) | [Italiano](README.it.md) | [中文](README.zh-CN.md)

[![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE) [![Windows x64](https://img.shields.io/badge/Windows-x64-0078D4?logo=windows&logoColor=white)](#compatibility-targets)

[![Download LemonSerialMonitor-Setup-x64.exe](https://img.shields.io/badge/download-LemonSerialMonitor--Setup--x64.exe-blue?logo=download)](https://github.com/CherrugDeveloper/LemonSerialMonitor/releases/latest/download/LemonSerialMonitor-Setup-x64.exe)

Lemon Serial Monitor (Lemon串口监控) is an MIT-licensed, open-source Windows x64 and Windows Server 2019/2022/2025 x64 serial-port monitor, COM-port monitor, and serial sniffer designed for read-only COM-port capture and serial traffic analysis. Commercial use is allowed. The kernel filter driver copies completed read, write, and control events without the desktop application opening or occupying the monitored COM port; the WPF UI, CLI, and MCP functionality support interactive inspection, automation, and AI-assisted hardware/software debugging. Compatibility targets include Windows 10/11 x64 and Windows Server 2019/2022/2025 x64. Server Core installs only non-UI components, and the validation limits are documented below.

The current version is `0.1.5` and is licensed under [MIT](LICENSE). Personal use, commercial use (including for-profit use and sale), modification, redistribution, and sublicensing are permitted. If you distribute copies or substantial portions of the software, you must retain `Copyright (c) 2026 qingningmneg` and the MIT permission notice. This project is a `CherrugDeveloper` fork of the original `qingningmneg` project.

## Compatibility targets

- Windows 10 x64
- Windows 11 x64 (including 24H2)
- Windows Server 2019 x64 (Desktop Experience / Server Core)
- Windows Server 2022 x64 (Desktop Experience / Server Core)
- Windows Server 2025 x64 (Desktop Experience / Server Core)

Server Core does not install the WPF desktop application. It installs only the driver, background service, AI/command-line interfaces, and documentation. Setup rejects x86, ARM64, unknown Windows Server builds, and environments where Secure Boot is enabled. The 0.1.5 installation files use local test signing: the driver, catalog, and applications are signed with a local test certificate rather than Microsoft production signing, so Setup imports the public test certificate and enables `TESTSIGNING` when required, which takes effect only after a restart. The software does not disable Secure Boot or bypass Windows code integrity; these targets are compatibility statements, not hardware certification.

Version 0.1.5 adds no end-to-end acceptance testing for driver installation, restart, capture, AI, and uninstall on a physical or virtual Server system. The 0.1.0 historical baseline confirmed physical Windows 11 x64 acceptance; the later versions remain compatibility targets, not hardware certification. See the [0.1.5 release notes](docs/RELEASE_NOTES_0.1.5.en.md) for the exact scope.

## How it differs from a conventional serial terminal or assistant

| Aspect | Lemon Serial Monitor | Typical serial terminal/assistant behavior |
| --- | --- | --- |
| Relationship to the COM port | The desktop UI does not open or take ownership of the monitored COM port; the kernel filter copies existing read/write activity. | The tool typically opens the COM port directly and participates in communication. |
| Data direction | Read-only monitoring; it does not actively send, inject, or replay data. | The tool can typically send data actively. |
| AI-assisted debugging | The protected local CLI/MCP interfaces expose captured events through pagination for AI-assisted hardware/software debugging. | Local automation and paginated interfaces depend on the specific tool. |

## Main features

- Monitor Read, Write, and configuration/control events on one or more serial ports without having the desktop application occupy the COM port.
- Three views: **List** (`列表`), **Dump**, and **Terminal** (`终端`).
- Display time, process, port, direction, operation code, status, length, flags, HEX, and text.
- Wrap-around HEX and text search; HEX accepts `??` as a single-byte wildcard.
- Copy multiple selected rows as spaced HEX, compact HEX, text, a C array, Python `bytes`, TSV, CSV, or JSON.
- `Ctrl+C` uses the currently selected copy format;`Ctrl+Shift+C` copies only the continuous spaced HEX data.
- Automatically persist sessions to a protected local database, then export CSV, TXT, or RAW after stopping.
- Use the local AI interface for status, ports, start/pause/resume/stop, session lists, paginated reads, waiting for new events, export, and protocol descriptions.
- Use a standard MCP stdio server. The AI interface does not expose an HTTP port and does not accept sending, injection, replay, or arbitrary file access.
- Run a graphical full uninstall that uses the protected installation record to remove software-owned files, services, drivers, filters, certificates, and data.

## Start monitoring in three minutes

1. Open the original application that uses the serial port and let it connect to the device normally.
2. Open Lemon Serial Monitor and click **Refresh Ports** (`刷新端口`).
3. Select the COM ports you want to inspect and enter a session filename such as `board-test.db`.
4. Click **Start** (`开始`).
5. Let the original application actually send or read data.
6. Switch among **List** (`列表`), **Dump**, and **Terminal** (`终端`) to inspect it.
7. When finished, click **Stop** (`停止`) first, then copy or export as needed.

If the list is empty, first confirm that you clicked **Start** and that the original application actually read from or wrote to the same COM port after monitoring started. The monitoring tool does not actively send data to the device.

With no serial device attached, seeing **Service connected** (`服务已连接`), an empty port list, and a temporarily unavailable driver after a refresh is normal. It does not mean the background service failed to start.

See the [User guide](docs/USER_GUIDE.en.md) for the complete UI instructions and [Troubleshooting](docs/TROUBLESHOOTING.en.md) for problem resolution.

## AI integration

The installed AI client is located here by default:

```text
C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe
```

If you chose another installation location, use the actual path.

Quick command-line checks:

```powershell
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' status --json
& 'C:\Program Files\Lemon串口监控\ai\Lemon.SerialMonitor.AI.exe' ports --json
```

Example MCP configuration:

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

See the [AI integration guide](docs/AI_INTEGRATION.en.md) for detailed setup steps. Commands, tools, fields, and integrity rules are documented in the [AI API reference](docs/AI_API_REFERENCE.en.md).

## Data and complete uninstall

Sessions and export files are stored by default in a protected `%ProgramData%` data directory. The uninstaller gives an explicit warning: **a full uninstall permanently deletes every session, export, setting, log, and AI state item produced by this software**. Export or back up anything you need to keep before uninstalling.

Start a full uninstall from **Settings → Apps → Installed apps**, select **Lemon串口监控** (Lemon Serial Monitor), and choose **Uninstall**. The uninstaller first closes the desktop application, AI client, and background service. Cleanup relies on the protected installation record and exact object identity; if an identity does not match, uninstall stops that deletion rather than guessing ownership. Only when the Windows kernel is still using the driver, a boot policy must be restored, or a file remains locked by the system does uninstall schedule a restart to continue cleanup and verify the remaining objects again.

## Build from source

The repository already contains the validated DOCX/PDF manuals required to build the installer. Building from source also requires Visual Studio 2022, the WDK, Spectre libraries, the .NET SDK (10.0.115+ or 11.0+), Pester, and Inno Setup 6.7.3. See [Build instructions](docs/BUILD.en.md) for the build, signing, test, and installer commands.

> **Note:** If you receive a prompt for the `Actor` parameter when running `Build-Installer.ps1`, this indicates an abnormal invocation. See the **"Important: The 'Actor' Parameter"** section in the [Build instructions](docs/BUILD.en.md) for the solution.

**PowerShell execution policy note:**

If you encounter "Script execution is disabled on this system" error, use one of these two methods:

1. **Execute with policy bypass** (recommended):
```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build-Installer.ps1 -Configuration Release
```

2. **Set permanent execution policy** (if needed):
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

Both methods enable the required PowerShell scripts for the build process.

See [Security](docs/SECURITY.en.md) for the security boundaries and threat model, and the [0.1.5 release notes](docs/RELEASE_NOTES_0.1.5.en.md) for version changes.

## Open-source license

Lemon Serial Monitor is open sourced by `qingningmneg` under the [MIT License](LICENSE). MIT permits personal and commercial use, modification, redistribution, sublicensing, and sale. Copies or substantial portions must retain `Copyright (c) 2026 qingningmneg` and the MIT permission notice. This project is a `CherrugDeveloper` fork of the original `qingningmneg` project. The software is provided "as is," without express or implied warranties; see [LICENSE](LICENSE) for the complete terms.

## Independent implementation

This project's code, protocols, session format, installation flow, and UI are independently implemented. It contains no binaries, icons, trademarks, private code, or other assets from other serial-port software.
