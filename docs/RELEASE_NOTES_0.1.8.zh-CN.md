# Cherrug串口监控 0.1.8 发布说明

[简体中文](RELEASE_NOTES_0.1.8.zh-CN.md) | [English](RELEASE_NOTES_0.1.8.en.md)

0.1.8 是一个维护和完整性更新，专注于确保 fork 版本的所有项目引用使用一致的 `CherrugSerialMonitor` 命名约定。

## 本版变化

### Fixed
- Standardized all project references to use `CherrugSerialMonitor` naming convention instead of `Lemon` branding
- Updated `Company` attribute in `Lemon.UninstallHelper.csproj` from `Lemon Serial Monitor` to `Cherrug Serial Monitor`
- Updated `ProductMarker` in `UninstallWorkBuilder.cs` to version `0.1.8`
- Fixed installer script path to look for `CherrugSerialMonitor.iss` instead of `cherrug-installer.iss`

### Changed
- Updated version numbers across all `.csproj` files to `0.1.8`
- Updated version numbers in `Build-Installer.ps1` and `cherrug-installer.iss` to `0.1.8`

## 发布文件

只能公开加载的六个文件：

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt 覆盖其他五个资产。下载后，请在运行 Setup 之前核对相同版本的列表。

## 安装与安全

0.1.8 仍使用本地测试证书，无Microsoft WHQL、Attestation 或生产签名。发布文件没有Microsoft生产信任链，也没有RFC 3161公共时间戳；本地测试签名不是生产发布签名的替代品。

安装程序验证负载、证书和哈希，随意导入公开证书后即可启用`TESTSIGNING`。系统策略变更和加载端口类筛选器可能需要重新启动。软件不会禁用Secure Boot；当Secure Boot启用或组织政策禁止`TESTSIGNING`时，安装会停止。

0.1.8 不会对现有的现代安装进行原位覆盖。不要直接覆盖正在运行的服务、加载的驱动程序或受保护的安装记录。

## 功能边界

- 监控为被动和只读方式：桌面应用程序和AI客户机不会打开监控的串行端口，内核过滤驱动程序仅复制已发生的读取、写入和支持的控制事件。
- 软件不提供主动发送、注入、修改、阻止或数据串行重放。
- CLI和MCP仅通过受保护的本地接口工作，并通过分页读取持久化捕获事件。它们不会监听HTTP/TCP或提供任意文件访问。

## 验证证据边界

0.1.8 延续了历史基线，添加了新的物理串行设备接受或Windows Server内核驱动端到端接受。重要环境仍需遵循历史基线文档进行验证。

## 更新与卸载

要从旧版本更新，请先停止监控并导出或备份您需要保留的数据，然后使用旧版本的卸载器执行完整卸载。重启后等待清理完成，再安装0.1.8。不要对旧版本进行原位覆盖。

完整卸载会永久删除此软件的会话、导出、设置、日志、缓存和AI状态，以及由软件拥有的服务、驱动、筛选、证书和程序文件。首先将必须保留的数据复制到软件管理目录之外。

## Fixed
- All项目引用已标准化为使用 `CherrugSerialMonitor` 命名约定
- 更新了 `Lemon.UninstallHelper.csproj` 中的 `Company` 属性
- 更新了 `UninstallWorkBuilder.cs` 中的 `ProductMarker` 版本为 `0.1.8`
- 修复了安装脚本路径