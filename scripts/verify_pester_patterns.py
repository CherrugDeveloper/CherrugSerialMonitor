#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Replicates the textual assertions from BrandGuard.Tests.ps1,
BilingualDocs.Tests.ps1 and License.Tests.ps1 so the contract can be
validated on a machine without PowerShell."""

import io
import os
import re
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

DOC_PAIRS = [
    ('README.md', 'README.en.md'),
    ('docs/INSTALL.md', 'docs/INSTALL.en.md'),
    ('docs/USER_GUIDE.md', 'docs/USER_GUIDE.en.md'),
    ('docs/AI_INTEGRATION.md', 'docs/AI_INTEGRATION.en.md'),
    ('docs/AI_API_REFERENCE.md', 'docs/AI_API_REFERENCE.en.md'),
    ('docs/TROUBLESHOOTING.md', 'docs/TROUBLESHOOTING.en.md'),
    ('docs/SECURITY.md', 'docs/SECURITY.en.md'),
    ('docs/BUILD.md', 'docs/BUILD.en.md'),
    ('docs/RELEASE_NOTES_0.1.0.md', 'docs/RELEASE_NOTES_0.1.0.en.md'),
    ('docs/RELEASE_NOTES_0.1.1.md', 'docs/RELEASE_NOTES_0.1.1.en.md'),
    ('docs/RELEASE_NOTES_0.1.5.md', 'docs/RELEASE_NOTES_0.1.5.en.md'),
]

SAFETY_TERMS = [
    'test certificate',
    'Secure Boot',
    'TESTSIGNING',
    'restart',
    'uninstall',
    'Windows Server',
    'not hardware certification',
]

INSTALLER_ASSET = 'CherrugSerialMonitor-Setup-x64.exe'
INSTALLER_PATHS = [
    'README.md',
    'README.en.md',
    'docs/INSTALL.md',
    'docs/INSTALL.en.md',
]

results = []


def check(name, ok, detail=''):
    results.append((name, ok, detail))
    status = 'PASS' if ok else 'FAIL'
    print('[{}] {}{}'.format(
        status,
        name,
        (' -> ' + detail) if (detail and not ok) else ''))


def read_rel(rel):
    path = os.path.join(REPO, rel)
    with io.open(path, 'r', encoding='utf-8', errors='replace') as handle:
        return handle.read()


def read_lines(rel):
    return read_rel(rel).splitlines()


def link_pattern(base):
    # Mimics Test-MarkdownLinkToBasename from Test-BilingualDocs.ps1
    escaped = re.escape(base)
    return re.compile(
        r'\]\(\s*<?(?:\./)?' + escaped +
        r'(?:#[^>\s)]*)?>?(?:\s+"[^"]*")?\s*\)',
        re.IGNORECASE)


def verify_bilingual_pairs():
    print('--- Bilingual docs pairs / links / safety terms ---')
    for chinese, english in DOC_PAIRS:
        cn_base = os.path.basename(chinese)
        en_base = os.path.basename(english)
        cn_text = read_rel(chinese)
        en_text = read_rel(english)
        check('{} links to {}'.format(chinese, en_base),
              bool(link_pattern(en_base).search(cn_text)))
        check('{} links to {}'.format(english, cn_base),
              bool(link_pattern(cn_base).search(en_text)))

    corpus = '\n'.join(read_rel(en) for _, en in DOC_PAIRS)
    for term in SAFETY_TERMS:
        check('English corpus contains safety term "{}"'.format(term),
              term in corpus)

    for rel in INSTALLER_PATHS:
        text = read_rel(rel)
        check('{} contains installer asset name'.format(rel),
              INSTALLER_ASSET in text)

    # Placeholder markers (TBD/TODO/FIXME, case-insensitive, word-bounded)
    placeholder = re.compile(r'\b(?:TBD|TODO|FIXME)\b', re.IGNORECASE)
    for rel in sorted({p for pair in DOC_PAIRS for p in pair}):
        match = placeholder.search(read_rel(rel))
        check('{} has no placeholder marker'.format(rel),
              match is None, match.group(0) if match else '')


def verify_brand_guard_workflow():
    print('--- Brand guard workflow ---')
    workflow = read_rel('.github/workflows/brand-guard.yml')
    check("workflow has 'push:'", 'push:' in workflow)
    check("workflow has 'pull_request:'", 'pull_request:' in workflow)
    check("workflow references brand script",
          'scripts/Test-CherrugBrand.ps1' in workflow)
    check("workflow has bilingual step",
          '- name: Check bilingual documentation' in workflow)
    check("brand step precedes bilingual step",
          workflow.find('run: ./scripts/Test-CherrugBrand.ps1') <
          workflow.find('- name: Check bilingual documentation'))
    check("bilingual step uses pwsh + script",
          bool(re.search(
              r'- name: Check bilingual documentation\s+shell: pwsh\s+'
              r'run: \./scripts/Test-BilingualDocs\.ps1', workflow)))


def verify_release_notes_contract():
    print('--- RELEASE_NOTES 0.1.5 contract ---')
    cases = [
        ('docs/RELEASE_NOTES_0.1.5.md', '# Cherrug串口监控 0.1.5 发布说明'),
        ('docs/RELEASE_NOTES_0.1.5.en.md',
         '# Cherrug Serial Monitor 0.1.5 Release Notes'),
        ('docs/RELEASE_NOTES_0.1.5.zh-CN.md', '# Cherrug串口监控 0.1.5 发布说明'),
    ]
    for rel, heading in cases:
        lines = read_lines(rel)
        check('{} line0 heading'.format(rel), lines[0] == heading,
              repr(lines[0]) if lines else '<empty>')
        check('{} line1 blank'.format(rel), len(lines) > 1 and lines[1] == '')
        expected = ('[简体中文](RELEASE_NOTES_0.1.5.zh-CN.md) | '
                    '[English](RELEASE_NOTES_0.1.5.en.md)')
        check('{} line2 reciprocal link'.format(rel),
              len(lines) > 2 and lines[2] == expected,
              repr(lines[2]) if len(lines) > 2 else '<missing>')


def verify_readme_current_links():
    print('--- README 0.1.5 links ---')
    zh = read_rel('README.zh-CN.md')
    en = read_rel('README.en.md')
    check('README.zh-CN current pattern',
          '当前版本为 `0.1.5`' in zh)
    check('README.zh-CN release link',
          bool(re.search(
              r'\[0\.1\.5 版本发布说明\]\(docs/RELEASE_NOTES_0\.1\.5\.zh-CN\.md\)',
              zh)))
    check('README.en current pattern',
          'The current version is `0.1.5`' in en)
    check('README.en release link',
          bool(re.search(
              r'\[0\.1\.5 release notes\]\(docs/RELEASE_NOTES_0\.1\.5\.en\.md\)',
              en)))


def verify_historical_baseline():
    print('--- Historical baseline ---')
    cn = read_rel('README.md')
    en = read_rel('README.en.md')
    check('README.md historical baseline',
          bool(re.search(r'0\.1\.0 历史基线[^\r\n]*Windows 11 x64 实机', cn)))
    check('README.md no 0.1.1 physical acceptance',
          not re.search(
              r'0\.1\.1[^\r\n]*Windows 11 x64 实机[^\r\n]*(?:完成|验收)', cn))
    check('README.en.md historical baseline',
          bool(re.search(
              r'0\.1\.0 historical baseline[^\r\n]*physical Windows 11 x64', en)))
    check('README.en.md no 0.1.1 physical acceptance',
          not re.search(
              r'0\.1\.1[^\r\n]*physical Windows 11 x64[^\r\n]*(?:completed|acceptance)',
              en))


def verify_build_six_asset_contract():
    print('--- BUILD 0.1.5 six-asset contract ---')
    cases = [
        ('docs/BUILD.md',
         '只包含六个可以公开上传的文件',
         r'SHA256SUMS\.txt[^\r\n]*覆盖[^\r\n]*另外五个资产'),
        ('docs/BUILD.en.md',
         'contains only six files that can be uploaded publicly',
         r'SHA256SUMS\.txt[^\r\n]*covers[^\r\n]*other five assets'),
    ]
    for rel, six, five in cases:
        text = read_rel(rel)
        check('{} has artifacts\\release\\0.1.5'.format(rel),
              'artifacts\\release\\0.1.5' in text)
        check('{} has -Version 0.1.5'.format(rel), '-Version 0.1.5' in text)
        check('{} six-asset pattern'.format(rel), six in text, six)
        check('{} five-hash pattern'.format(rel), bool(re.search(five, text)),
              five)


def verify_local_test_cert():
    print('--- Local test signed 0.1.5 ---')
    cases = [
        ('docs/INSTALL.md', r'0\.1\.5 的安装文件使用本地测试签名'),
        ('docs/INSTALL.en.md',
         r'The 0\.1\.5 installation files use local test signing'),
        ('docs/SECURITY.md', r'0\.1\.5 使用本地测试证书'),
        ('docs/SECURITY.en.md', r'Version 0\.1\.5 uses a local test certificate'),
    ]
    for rel, pattern in cases:
        text = read_rel(rel)
        check('{} matches {}'.format(rel, pattern),
              bool(re.search(pattern, text)))


def verify_historical_server():
    print('--- Historical 0.1.0 Server evidence ---')
    cases = [
        ('docs/INSTALL.md',
         r'0\.1\.0 发布前[^\r\n]*没有任何 Server 实机或虚拟机'),
        ('docs/INSTALL.en.md',
         r'Before the 0\.1\.0 release[^\r\n]*no physical or virtual Server system'),
    ]
    for rel, pattern in cases:
        text = read_rel(rel)
        check('{} matches {}'.format(rel, pattern),
              bool(re.search(pattern, text)))


def verify_manual_builder():
    print('--- Manual builder 0.1.5 contract ---')
    builder = read_rel('scripts/docs/build_commmonitor_manual.py')
    exact = [
        'doc.core_properties.comments = "Cherrug串口监控 0.1.5 完整操作手册"',
        '"AppVersion": "0.1.5"',
        'WINDOWS 串口被动监控  |  0.1.5',
        '文档版本：0.1.5  |  2026-07-18',
        'doc.core_properties.modified = datetime(2026, 7, 18, tzinfo=timezone.utc)',
        'doc.core_properties.revision = 3',
        '双击“CherrugSerialMonitor-Setup-x64.exe”。',
        'def set_cant_split(row)',
        'OxmlElement("w:cantSplit")',
        'set_cant_split(row)',
    ]
    for text in exact:
        check('builder has {!r}'.format(text), text in builder)

    patterns = [
        r'0\.1\.5 驱动使用本地测试证书',
        r'0\.1\.5 不支持在已有新式安装上原地覆盖',
        r'0\.1\.5[^\r\n]*没有新增[^\r\n]*Server[^\r\n]*驱动[^\r\n]*端到端验收',
    ]
    for pattern in patterns:
        check('builder matches {}'.format(pattern),
              bool(re.search(pattern, builder)))

    check('builder omits legacy installer name',
          'Cherrug串口监控-安装程序-x64.exe' not in builder)


def verify_license_contract():
    print('--- MIT license distribution contract ---')
    license_text = read_rel('LICENSE')
    for text in (
            'MIT License',
            'Copyright (c) 2026 qingningmneg',
            'to use, copy, modify, merge, publish, distribute, sublicense, and/or sell',
            'The above copyright notice and this permission notice shall be included'):
        check('LICENSE has {!r}'.format(text), text in license_text)

    builder = read_rel('scripts/docs/build_commmonitor_manual.py')
    for text in (
            'LICENSE_PATH = ROOT / "LICENSE"',
            '开源与署名',
            '允许商业使用和盈利',
            'Copyright (c) 2026 qingningmneg',
            '附录：MIT License',
            'license_text = LICENSE_PATH.read_text(encoding="utf-8")',
            'The above copyright notice and this permission notice shall be included'):
        check('manual builder has {!r}'.format(text), text in builder)

    build_all = read_rel('scripts/Build-All.ps1')
    build_installer = read_rel('scripts/Build-Installer.ps1')
    for text in (
            "Get-Content -LiteralPath $licensePath -Raw -Encoding UTF8",
            "Copy-Item -LiteralPath $licensePath -Destination $licenseTxtPath",
            "Copy-Item -LiteralPath $licensePath -Destination $packageLicensePath",
            "Join-Path $repoRoot 'LICENSE'",
            "Join-Path $docsOutput 'LICENSE.txt'",
            "Join-Path $phaseRoot 'LICENSE'",
            "Join-Path $repoRoot 'installer\\third-party\\SOURCE.md'",
            "Join-Path $docsOutput 'third-party\\SOURCE.md'",
            "Join-Path $repoRoot 'installer\\third-party\\Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'",
            "Join-Path $docsOutput 'third-party\\Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'"):
        check('Build-All.ps1 has {!r}'.format(text), text in build_all)

    for payload in (
            'docs\\LICENSE.txt',
            'LICENSE',
            'docs\\third-party\\SOURCE.md',
            'docs\\third-party\\Inno-Setup-Chinese-Simplified-Translation.LICENSE.txt'):
        check('Build-Installer.ps1 payload contains {!r}'.format(payload),
              payload in build_installer)

    readme_cn = read_rel('README.md')
    for text in ('MIT', '商业使用', 'Copyright (c) 2026 qingningmneg', 'MIT 许可声明'):
        check('README.md has {!r}'.format(text), text in readme_cn)
    for text in ('个人使用免费', '仅限个人使用', '非商业'):
        check('README.md omits {!r}'.format(text), text not in readme_cn)

    front_cn = readme_cn.split('\n## ')[0]
    for text in (
            'MIT', '商业使用', 'Windows x64',
            'Windows Server 2019/2022/2025 x64', '串口监控',
            'COM 端口监控', 'COM 端口抓包', '串口嗅探', '串口通信分析',
            'CLI', 'MCP', 'AI 辅助软硬件调试',
            'Copyright (c) 2026 qingningmneg', 'MIT 许可声明'):
        check('README.md front matter has {!r}'.format(text),
              text in front_cn)

    readme_en = read_rel('README.en.md')
    for text in ('MIT', 'commercial use', 'Copyright (c) 2026 qingningmneg',
                 'MIT permission notice'):
        check('README.en.md has {!r}'.format(text), text in readme_en)
    for text in ('free for personal use', 'personal use only', 'noncommercial'):
        check('README.en.md omits {!r}'.format(text),
              text not in readme_en.lower())

    front_en = readme_en.split('\n## ')[0]
    for text in (
            'MIT-licensed', 'open-source', 'commercial use', 'Windows x64',
            'Windows Server 2019/2022/2025 x64', 'serial-port monitor',
            'COM-port monitor', 'serial sniffer', 'COM-port capture',
            'serial traffic analysis', 'CLI', 'MCP',
            'AI-assisted hardware/software debugging',
            'Copyright (c) 2026 qingningmneg', 'MIT permission notice'):
        check('README.en.md front matter has {!r}'.format(text),
              text in front_en)

    disclosure = read_rel('installer/TEST_CERTIFICATE_AGREEMENT.zh-CN.txt')
    for text in ('MIT', 'Copyright (c) 2026 qingningmneg', '保留版权声明和本许可声明'):
        check('disclosure has {!r}'.format(text), text in disclosure)


def verify_forbidden_brand():
    print('--- Forbidden brand ---')
    forbidden = 'Comm' + 'Monitor ' + ''.join(chr(c) for c in (
        0x4E32, 0x53E3, 0x76D1, 0x63A7, 0x7CBE, 0x7075))
    guard = read_rel('scripts/Test-CherrugBrand.ps1')
    check('guard omits forbidden literal', forbidden not in guard)


def main():
    verify_bilingual_pairs()
    verify_brand_guard_workflow()
    verify_release_notes_contract()
    verify_readme_current_links()
    verify_historical_baseline()
    verify_build_six_asset_contract()
    verify_local_test_cert()
    verify_historical_server()
    verify_manual_builder()
    verify_license_contract()
    verify_forbidden_brand()

    failures = [name for name, ok, _ in results if not ok]
    print('\n{} checks, {} failures'.format(
        len(results), len(failures)))
    if failures:
        for name in failures:
            print('  FAILED:', name)
        sys.exit(1)
    print('ALL CHECKS PASSED')


if __name__ == '__main__':
    main()