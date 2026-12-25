# 来源与本地构建

## 上游

本仓库独立导入官方 ZIP，不属于 GitHub 原生 Fork 网络。`upstream` 保存原版文件快照，`dev` 用于开发，`main` 保存可用版本。

- [官方 v2.7.2 发布页](https://github.com/EasyTier/EasyTier/releases/tag/v2.7.2) · [原版 Magisk ZIP](https://github.com/EasyTier/EasyTier/releases/download/v2.7.2/Easytier-Magisk-v2.7.2.zip)
- SHA-256 为 `7e63946dc879f551846a6d9bce3b9b6f31a0f0e311aee38aba213004510aa69d`。
- [完整对应源码](https://github.com/EasyTier/EasyTier/archive/refs/tags/v2.7.2.tar.gz) · [官方构建流程](https://github.com/EasyTier/EasyTier/blob/v2.7.2/.github/workflows/core.yml) · [模块脚本](https://github.com/EasyTier/EasyTier/tree/v2.7.2/easytier-contrib/easytier-magisk) · [配置生成器](https://github.com/EasyTier/EasyTier/tree/v2.7.2/easytier-web/config-generator)
- 本仓库直接使用该发布包中的 ARM64 Core、CLI、Web 和 Vue/WASM 产物，不另行编译它们。自用版脚本与移动界面源文件位于仓库根目录和 `webroot/`。

## 修改记录

| 日期 | 版本 | 变化 |
| --- | --- | --- |
| 2026-12-26 | v1.0.1 | 双向 IPv4 共享转发、独立控制开关、管理器快捷操作、安装备份和移动端 WebUI，修复 Android mksh 文件锁兼容问题 |
| 2026-12-26 | v1.0.2 | 标明自用归档与维护者，更新界面示例及构建目录，附带许可文本 |

## 从克隆构建

在 Linux 上使用 Git、Python 3.9+、Bash 和完整 Git 历史。安装包读取工作树中已跟踪的文件，修改后需先提交。不要使用个人网络配置构建发行包。

```sh
git clone https://github.com/tentzflip-max/ZFlip5-EasyTier-Archive.git
cd ZFlip5-EasyTier-Archive
git diff --stat origin/upstream...HEAD
python3 package.py
```

`build/` 下生成安装包、SHA-256 文件、源码 ZIP 和基于原始导入提交的补丁。补丁应对官方解压目录使用 `git apply --binary`，无需重复应用在自用版源码上。构建检查 ZIP 完整性、脚本语法与权限，以及上游二进制和前端资源一致性。不同构建的 ZIP 文件时间可能不同。

## 验证

控制测试需要 C 编译器。网络测试需要支持用户与网络命名空间的系统、util-linux、iproute2、iptables 和 ping。测试先隔离网络，再设置临时防火墙规则。界面测试使用 Node.js 22+、Playwright 和本地 Chromium，生成的示例图位于 `build/`。

```sh
bash tests/control.sh
unshare -Urn bash tests/network.sh
npm install --no-save --no-package-lock playwright-core@1.66.1
CHROME=/usr/bin/chromium node tests/ui.cjs
```

升级上游时先核验新发布包，单独更新原版快照，并同步调整打包脚本中的基线校验。合入定制修改后应复测真机启停、共享接口切换、双向访问和重启恢复。WebUI 的更新检查不会替换核心。

## 自动检查

[GitHub Actions](../.github/workflows/archive.yml) 在推送 main 或版本标签时运行，也可手动触发。它执行控制测试、构建和校验，在摘要中列出上游稳定版，保留构建产物 7 天。版本发布由维护者手动完成。
