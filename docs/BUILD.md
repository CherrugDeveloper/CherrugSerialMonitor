# Cherrug串口监控构建说明

[Italiano](BUILD.it.md) | [English](BUILD.en.md) | [简体中文](BUILD.zh-CN.md)

本文面向需要从源码构建、测试和生成安装包的开发者。普通使用者请直接下载 Release 安装包。

## PowerShell 执行策略

如果在运行 PowerShell 脚本时遇到 **"无法在此系统上运行脚本"** 错误，请使用本文档中示例的 `-ExecutionPolicy Bypass` 标志，或配置永久策略：

```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

## 开发机要求

- Windows x64
- Visual Studio 2022
- MSVC x64 C++ 工具
- Visual Studio WDK 组件和 WDK 10.0.26100
- 对应工具集的 Spectre 缓解库
- `global.json` 指定的 .NET SDK 10.0.301（项目目标为 .NET 8）
- PowerShell 5.1 或更高版本
- Pester 4.10.1
- 官方 Inno Setup 6.7.3

安装 Inno Setup：

```powershell
winget install --id JRSoftware.InnoSetup --version 6.7.3 --exact
```

## 只运行托管测试

```powershell
dotnet restore .\CherrugSerialMonitor.sln
dotnet test .\CherrugSerialMonitor.sln --configuration Release --no-restore --nologo
```

## 运行安装安全测试

```powershell
Import-Module Pester
Invoke-Pester -Path .\tests\powershell -Output Detailed
```

## 构建完整载荷

非签名的开发构建：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-All.ps1 `
  -Configuration Release -Version 0.1.6
```

生成可用于本机测试签名安装包的载荷：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-All.ps1 `
  -Configuration Release `
  -TestSignDriver -Version 0.1.6
```

该命令会：

- 恢复依赖并运行全部托管测试
- 运行全部 Pester 安装/卸载安全测试
- 发布 x64 自包含桌面、服务、AI 和卸载助手
- 构建 x64 Release KMDF 驱动并运行代码分析
- 生成 CAT、创0.1.6 历史基线或复用当前用户不可导出的测试签名证书
- 签名驱动、目录、桌面程序、服务、AI 客户端和卸载助手
- 组装 `artifacts\phase1`
- 生成严格的 `SHA256SUMS.txt`

## 生成单文件图形安装包

### 可用参数

`Build-Installer.ps1` 脚本接受以下参数：

| 参数 | 类型 | 值 | 默认值 | 说明 |
|------|------|----|--------|------|
| `Configuration` |  string | `Debug`, `Release` | `Release` | 构建类型 |
| `SkipPayloadBuild` | 开关 | — | `false` | 跳过载荷构建 |
| `SkipSigning` | 开关 | — | `false` | 生成未签名的安装器（仅限调试） |
| `TimestampUrl` | string | RFC 3161 HTTPS 地址 | 无 | 签名的公共时间戳 |

> **重要提示**：此脚本**不需要** `-Version` 参数。版本值在内部硬编码为 `0.1.6` 与主项目匹配。某些之前的文档可能错误地显示 `-Version 0.1.6`。

### 生成安装器

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Build-Installer.ps1 `
  -Configuration Release
```

默认会先调用完整载荷构建。已有经过验证的载荷时可以使用 `-SkipPayloadBuild`；只有明确要保留未签名安装器用于调试时才使用 `-SkipSigning`。

默认测试签名构建不请求公共时间戳。只有拥有可用的 RFC 3161 HTTPS 服务并明确需要时，才传入 `-TimestampUrl`；发布记录必须准确说明文件是否真的带时间戳，不能把普通 Authenticode 签名写成带公共时间戳的正式签名。

### 重要："Actor" 参数

`Update-CherrugMonitorOwnershipManifestCas` 函数位于安装模块 (`CherrugMonitor.InstallHelpers.psm1`) 中，需要 `Actor` 参数，允许值为 `Task5` 或 `Helper`。**但此参数不被 `Build-Installer.ps1` 使用**或任何标准构建脚本。

如果在运行 `Build-Installer.ps1` 时收到 `Actor` 参数的提示，这表明：

1. **正在运行的不是正确的脚本** - `Build-Installer.ps1` 从未调用 `Update-CherrugMonitorOwnershipManifestCas`
2. 可能已加载之前的 PowerShell 模块
3. 可能在误操作的测试环境中

**解决方案**：在生成安装器前，请确保模块未加载：
```powershell
Remove-Module CherrugMonitor.InstallHelpers -Force -ErrorAction SilentlyContinue
```

输出：

```text
artifacts\installer\Cherrug串口监控-安装程序-x64.exe
artifacts\release\0.1.6\
```

`artifacts\installer\Cherrug串口监控-安装程序-x64.exe` 是本地构建源文件名；`artifacts\release\0.1.6` 中的公开下载名与它分离，目录只包含六个可以公开上传的文件：

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

`SHA256SUMS.txt` 覆盖另外五个资产。构建脚本会核对 Inno Setup 精确版本和官方 Authenticode 发布者，不接受未知编译器替代品；还会签名安装程序并在组装后重新核对六个文件、版本资源、签名证书和清单中五个资产的全部哈希。

安装向导使用项目内固定版本的简体中文翻译文件。来源、提交号、SHA-256 和 MIT 许可证分别记录在 `installer\third-party\SOURCE.md` 与同目录许可证文件中。

已有发布目录时，可以再次独立验证：

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass `
  -File .\scripts\Test-ReleaseBundle.ps1 `
  -Version 0.1.6
```

验证成功时会输出 `Status: Verified`、安装程序 SHA-256、签名证书指纹和文件数量；目录多出、缺少或被修改任何文件都会失败。

## 构建操作手册

仓库的 `manual` 目录已经包含通过逐页检查的 DOCX 和 PDF，普通源码构建会直接使用这两个文件，不需要先安装 Python 或 LibreOffice。

只有修改手册生成脚本或手册内容时，才需要重新生成。先安装 Python 3.12、LibreOffice 26.2.4，再0.1.6 历史基线立独立环境并安装锁定版本：

```powershell
py -3.12 -m venv .\.venv-docs
& .\.venv-docs\Scripts\python.exe -m pip install `
  -r .\scripts\docs\requirements.txt
& .\.venv-docs\Scripts\python.exe `
  .\scripts\docs\build_commmonitor_manual.py
```

把 DOCX 复制到纯英文临时目录，用独立 LibreOffice 配置转换成 PDF，再渲染全部页面。这样不会与正在运行的 LibreOffice 共用配置，也能避开部分环境对非英文路径的兼容问题：

```powershell
$manualStage = Join-Path $env:TEMP ("cherrug-manual-" + [guid]::NewGuid().ToString("N"))
$manualInput = Join-Path $manualStage "input"
$manualOutput = Join-Path $manualStage "output"
$manualProfile = Join-Path $manualStage "profile"
New-Item -ItemType Directory -Path $manualInput, $manualOutput, $manualProfile | Out-Null
Copy-Item .\artifacts\manual\Cherrug串口监控-完整操作手册.docx `
  (Join-Path $manualInput "manual.docx")

$profileUri = [uri]::new($manualProfile).AbsoluteUri
& "$env:ProgramFiles\LibreOffice\program\soffice.com" `
  "-env:UserInstallation=$profileUri" `
  --headless --nologo --nofirststartwizard --norestore `
  --convert-to pdf --outdir $manualOutput `
  (Join-Path $manualInput "manual.docx")

Copy-Item (Join-Path $manualOutput "manual.pdf") `
  .\artifacts\manual\Cherrug串口监控-完整操作手册.pdf

& .\.venv-docs\Scripts\python.exe `
  .\scripts\docs\render_pdf_pages.py `
  .\artifacts\manual\Cherrug串口监控-完整操作手册.pdf `
  --output-dir .\tmp\manual-render
```

必须逐页检查无缺字、重叠、断表和乱码。确认无误后，再用新生成的 DOCX/PDF 替换仓库 `manual` 目录中的同名文件，并重新运行全部测试和安装包构建。

## 最终检查

```powershell
git diff --check
dotnet test .\CherrugSerialMonitor.sln --configuration Release --no-restore --nologo
Invoke-Pester -Path .\tests\powershell -Output Detailed
```

还应检查：

- 安装包 SHA-256
- EXE/SYS/CAT 签名器指纹一致
- 载荷清单没有缺文件、多文件或路径逃逸
- Git 公开文件不含证书私钥、令牌、用户路径、日志或会话数据
- Windows 10/11 与已实际执行的 Server 平台/契约测试；Server 托管任务不能替代驱动端到端验收
- 安装、重启、真实串口监控、AI 读取、完整卸载和残留核验记录

不要把"编译成功"当成"安装包可发布"。内核驱动版本必须有真实系统门禁和可恢复卸载证据。

## 处理临时文件

如果构建脚本报告源码树不干净（例如出现类似 `?? src/CherrugMonitor.App/CherrugMonitor.App_2pvalsym_wpftmp.csproj` 的警告），请先清理临时文件：

```powershell
# 清理 WPF 临时项目文件
Get-ChildItem -Path .\src -Recurse -Filter "*_wpftmp.csproj" -ErrorAction SilentlyContinue | Remove-Item -Force
Get-ChildItem -Path .\src -Recurse -Filter "*2pvalsym*" -ErrorAction SilentlyContinue | Remove-Item -Force
```

这些临时文件由 Visual Studio / WPF 编译器在构建期间生成，属于构建产物而非源码。`.gitignore` 已配置忽略此类模式，确保在干净的工作树上才能构建安装包。