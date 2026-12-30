# Cherrug Serial Monitor

[Italiano](README.it.md) | [简体中文](README.zh-CN.md) | [English](README.en.md)

[![Latest Version](https://img.shields.io/github/v/release/CherrugDeveloper/CherrugSerialMonitor?display_name=tag&sort=semver&label=release)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases/latest) [![Total Downloads](https://img.shields.io/github/downloads/CherrugDeveloper/CherrugSerialMonitor/total?label=downloads)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases) [![MIT License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

[![Download CherrugSerialMonitor-Setup-x64.exe](https://img.shields.io/badge/download-Cherrug.SerialMonitor-Setup-x64.exe-blue?logo=download)](https://github.com/CherrugDeveloper/CherrugSerialMonitor/releases/latest/download/CherrugSerialMonitor-Setup-x64.exe)

MIT-licensed | open-source | MIT | commercial use | Windows x64 | Windows Server 2019/2022/2025 x64 | Windows Server 2019/2022/2025/2026 x64 | serial-port monitor | COM-port monitor | serial sniffer | COM-port capture | serial traffic analysis | CLI | MCP | AI-assisted hardware/software debugging | Copyright (c) 2026 qingningmneg | MIT permission notice

0.1.0 historical baseline: physical Windows 11 x64 real-world testing

Cherrug Serial Monitor is a free and open-source (MIT-licensed) serial port monitoring tool that supports read-only mode monitoring of COM ports, allowing commercial use. It is ideal for COM port monitoring, serial packet capture, and serial communication protocol analysis. Compatible with Windows 10/11 x64 and Windows Server 2019/2022/2025/2026 x64.

The kernel-level filter driver copies only completed read, write, and control events; the desktop application does not directly open or hold the COM port being monitored; the WPF interface, CLI and MCP support manual inspection, automation and AI-assisted hardware/software debugging. Compatible with Windows 10/11 x64 and Windows Server 2019/2022/2025/2026 x64.

The current version is `0.1.22`

The current version is `0.1.22`, released under the MIT license. Personal and commercial use (including profit and sale purposes), modifications, redistribution, licensing and sale are permitted. Distributing copies or substantial portions of the software requires maintaining attribution `Copyright (c) 2026 qingningmneg` and the MIT permission notice. This project is a branch of `CherrugDeveloper` of the original project `qingningmneg`.

See the [0.1.22 release notes](docs/RELEASE_NOTES_0.1.22.en.md).

## 3 Minutes to Start Monitoring

1. Open the software that normally uses the serial port and connect to the device in standard mode.
2. Open Cherrug Serial Monitor. The main executable is `Cherrug.SerialMonitor.exe` and click "Refresh Ports".
3. Select the ports to monitor and enter a session file name, for example `board-test.db`.
4. Click "Start".
5. Allow the original software to actually send or receive data.
6. Switch between **List**, **Dump**, **Terminal** to view the data.
7. When done, first click "Stop", then copy or export the necessary data.

If the list is empty, verify that you clicked "Start" and that the original software has actually read or written to the same COM port after starting the monitor. The monitoring tool does not actively send data to the device.

## Main Features

- Monitors Read, Write and configuration/control events on one or more serial ports without occupying the COM port from the desktop application
- Three viewing modes: **List**, **Dump**, **Terminal**
- Displays timestamp, process, port, direction, opcode, status, length, flag, HEX and text
- Cycle search for HEX and text; HEX accepts `??` as a single-byte wildcard
- After multiple selection, you can copy in formats: space-separated HEX, compact HEX, text, C array, Python `bytes`, TSV, CSV or JSON
- `Ctrl+C` uses the current selected copy format; `Ctrl+Shift+C` copies only contiguous HEX data
- Sessions are automatically written to a protected local database; after stopping, export to CSV, TXT or RAW
- Local AI interface supports: state, ports, start/pause/resume/stop, session list, paginated reading, waiting for new events, export and protocol description
- The AI interface provides a standard MCP stdio server. The AI interface does not expose HTTP ports and does not accept send, inject, replay or arbitrary file access
- Graphical complete uninstall that precisely removes files, services, drivers, filters, certificates and data according to protected installation records

## Compatibility Targets

- Windows 10 x64
- Windows 11 x64 (including 24H2)
- Windows Server 2019 x64 (Desktop Experience / Server Core)
- Windows Server 2022 x64 (Desktop Experience / Server Core)
- Windows Server 2025 x64 (Desktop Experience / Server Core)
- Windows Server 2026 x64 (Desktop Experience / Server Core)

Server Core does not install the WPF desktop application. Only the driver, background service, AI/CLI interface and documentation are installed. The installer rejects x86 builds, ARM64 builds, unknown Windows Server versions and environments with Secure Boot enabled.

See the [0.1.22 release notes](docs/RELEASE_NOTES_0.1.22.en.md).

## Differences from Traditional Serial Terminal/Assistant

| Aspect | Cherrug Serial Monitor | Traditional Serial Terminal/Assistant |
|--------|------------------------|-------------------------------------|
| COM Port Relationship | Desktop interface does not open or hold the monitored COM port; kernel filter copies already completed read/write activities | Tools directly open the COM port and participate in communication |
| Data Direction | Read monitoring only; does not actively send, inject or replay data | Usually allows active data transmission |
| AI Debugging | Protected local CLI/MCP interface exposes captured events paginated for AI hardware/software debugging | Local automation and paginated interfaces depend on specific tools |

## Data and Complete Uninstall

Sessions and export files are saved by default to a protected `%ProgramData%` data directory. The uninstaller clearly warns: **a complete uninstall permanently deletes all sessions, exports, settings, logs and AI state generated by this software**. Before uninstalling, export or back up any data to preserve.

Launch the complete uninstall from **Settings → Apps → Installed Apps**, select **Cherrug Serial Monitor**, and choose **Uninstall**. The uninstaller first closes the desktop application, AI client, and background service. Cleanup relies on protected installation records and exact object identities; if an identity does not match, the uninstall stops that deletion rather than guessing ownership. Only when the Windows kernel is still using the driver, a startup policy requires a restore or a file remains locked by the system, the uninstall schedules a restart to continue cleanup and verify remaining objects.

## Building from Source

The repository includes verified DOCX/PDF manuals. Building from source requires: Visual Studio 2022, WDK, Spectre libraries, .NET SDK, Pester and Inno Setup 6.7.3. See the [Build Instructions](docs/BUILD.md) for build, sign, test and installer commands.

> **Note:** If you receive a prompt for the `Actor` parameter when running `Build-Installer.ps1`, this indicates an abnormal invocation. See the **"Important: Actor Parameter"** section in the [Build Instructions](docs/BUILD.md) for the solution.

**PowerShell Execution Policy:**

If you encounter the error "Script execution is disabled on this system", you can use one of the following two methods:

1. **Execute with policy bypass (recommended):**
   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\Build-Installer.ps1 -Configuration Release
   ```

2. **Permanent policy configuration (if needed):**
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

Both methods enable the required PowerShell scripts for the build process.

See the [Security Model](docs/SECURITY.md) for security limits and threat model.

## MIT License

Cherrug Serial Monitor is an open-source project created by qingningmneg under the [MIT](LICENSE) license. The MIT license permits use and commerce, modifications, redistribution, licensing and sale; distribution of copies or substantial portions requires maintaining attribution `Copyright (c) 2026 qingningmneg` and the MIT permission notice. This project is a branch of `CherrugDeveloper` of the original project `qingningmneg`. The software is provided "as is", without express or implied warranties; see [LICENSE](LICENSE) for the complete terms.

## Independent Implementation

The code, protocols, session formats, installation flows and interfaces of this project are independent implementations. They contain no binary files, icons, trademarks, private code or materials from other serial-port software.

## Version History

- **0.1.22** (2026-12-25): Version update to 0.1.22
- **0.1.15** (2026-12-23): Version update to 0.1.15
- **0.1.8** (2026-12-17): Version update with minor fixes and SQLite Security Update
- **0.1.7** (2026-12-17): Version update with minor fixes
- **0.1.6** (2026-12-16): Integrity update and fixes
- **0.1.15** (2026-12-15): Update with new features
- **0.1.0**: Historical baseline