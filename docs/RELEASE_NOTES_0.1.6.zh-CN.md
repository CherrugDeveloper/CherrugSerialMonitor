# Cherrug串口监控 0.1.6 发布说明

[简体中文](RELEASE_NOTES_0.1.6.zh-CN.md) | [English](RELEASE_NOTES_0.1.6.en.md) | [中文简体](RELEASE_NOTES_0.1.6.md)

0.1.6 是维护与发布完整性更新，重点是版本一致性校验和修复 README 测试故障；它不是新增捕获能力、界面功能或 AI 功能的版本。

## 本版变化

### Fixed
- Resolved README test failures by updating README files with correct installer asset names and version references
- Fixed self-referencing link in README.md: changed `[Italiano](README.md)` to `[Italiano](README.it.md)`
- Added fork attribution to README files: project forked from qingningmneg/CherrugSerialMonitor, maintained by CherrugDeveloper
- Updated README.md front matter to include "Windows Server 2019/2022/2025 x64" requirement

### Changed
- Updated README.zh-CN.md with corrected download links pointing to CherrugDeveloper repository
- Added CherrugSerialMonitor-Setup-x64.exe download badge to README.md and README.zh-CN.md

## 发布文件

只包含六个可以公开上传的文件：

1. `CherrugSerialMonitor-Setup-x64.exe`
2. `CherrugSerialMonitor-User-Manual-zh-CN.pdf`
3. `RELEASE-NOTES.md`
4. `BUILD-INFO.json`
5. `LICENSE.txt`
6. `SHA256SUMS.txt`

SHA256SUMS.txt覆盖另外五个资产。下载后应先核对同一版本的清单，再运行安装程序。

## 安装与安全

0.1.6 仍使用本地测试证书，不是微软 WHQL、Attestation 或生产签名。发布文件没有微软生产信任链，也没有 RFC 3161 公共时间戳；本地测试签名不能替代正式发布签名。

安装程序会核对载荷、证书和哈希，在明确征得同意后导入公钥证书，并在需要时启用 `TESTSIGNING`。系统策略变化和 Ports 类过滤器加载可能要求重启。软件不会关闭安全启动；安全启动开启或组织策略禁止 `TESTSIGNING` 时，安装会停止。

0.1.6 不在已有新式安装上执行原地覆盖，也不要直接覆盖正在运行的服务、已加载的驱动或受保护安装记录。

## 功能边界

- 监控是被动、只读的：桌面程序和 AI 客户端不打开被监控 COM 端口，内核过滤驱动只复制已经发生的读写和受支持控制事件。
- 软件不提供主动发送、注入、修改、阻断或重放串口数据的能力。
- CLI 和 MCP 仅通过受保护的本机接口工作，按页读取持久化捕获事件；不监听 HTTP/TCP，也不提供任意文件访问。

## 验证证据边界

0.1.6 延续了历史基线，未新增物理串口设备验收或 Windows Server 内核驱动端到端验收。相关环境应遵循历史基线文档进行验证。

## 更新与卸载

从旧版本更新时，先停止监控并导出或备份需要保留的数据，再使用旧版本卸载程序执行完整卸载；按提示重启并等待清理完成后，安装 0.1.6。不要原地覆盖旧版本。

完整卸载会永久删除本软件的会话、导出、设置、日志、缓存和 AI 状态，以及软件拥有的服务、驱动、过滤器、证书和程序文件。需要保留的数据必须先复制到软件管理目录之外。