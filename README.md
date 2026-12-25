# Z Flip5 · EasyTier 自用归档

**非官方个人项目** · [tentzflip-max](https://github.com/tentzflip-max) 维护 · ARM64 · KernelSU

我用一台 Galaxy Z Flip5 充当移动网关，让连接手机热点的设备能访问远端局域网，也让远端设备能主动访问热点子设备。这里归档这台手机使用的模块、修改记录和可回退的安装包，按个人需要更新。

[自用版下载](https://github.com/tentzflip-max/ZFlip5-EasyTier-Archive/releases/latest) · [EasyTier 官方项目](https://github.com/EasyTier/EasyTier) · [官方原版下载](https://github.com/EasyTier/EasyTier/releases/tag/v2.7.2) · [构建与差异](docs/development.md)

> **安装前请注意**　自用版沿用官方模块 ID `easytier_magisk`。刷入会覆盖同 ID 模块，无法并排安装。请先备份现有配置和原安装包。本项目与 EasyTier 官方团队无隶属关系。

## 界面

| 首页 | 深色模式 | 配置 | 设置 |
| :---: | :---: | :---: | :---: |
| ![组网与转发](docs/screenshots/et-home.png) | ![深色首页](docs/screenshots/et-dark.png) | ![配置表单](docs/screenshots/et-config.png) | ![版本信息](docs/screenshots/et-settings.png) |

截图来自模拟环境，使用文档示例地址。模块版本和 EasyTier 核心版本分别管理。

## 相对上游 v2.7.2 的修改

| 操作 | 官方 Magisk 模块 | Z Flip5 自用版 |
| --- | --- | --- |
| 管理器「执行」 | 切换共享转发 | 切换当前组网启停 |
| 共享转发 | 共享设备发起，反向放行回包 | 允许双方主动发起 IPv4 连接，限定实际共享接口和网段 |
| 启动控制 | 随模块启用状态启动 | 当前运行、自启动、双向转发分别控制 |
| WebUI | 官方配置表单、校验和保存 | 保留官方表单，增加状态、控制、日志及上游版本检查 |

## 安装与组网

1. 在 [Releases](https://github.com/tentzflip-max/ZFlip5-EasyTier-Archive/releases) 下载 `ZFlip5-EasyTier-Archive-v…-arm64.zip` 和同名 `.sha256`。在下载目录执行 `sha256sum -c ZFlip5-EasyTier-Archive-v1.0.2-arm64.zip.sha256` 核验。GitHub 自动生成的 Source code 不是刷机包。
2. 用 KernelSU 安装 ZIP，重启后打开模块 WebUI。首次安装默认关闭自启动和转发。
3. 在「配置」填写自己的网络身份、密码、节点和虚拟地址，保存后启动。若存在 `config/command_args`，它优先于 TOML，表单会禁止保存。请勿把自己的配置提交到仓库。
4. 使用 TUN，并启用 `proxy_forward_by_system = true`。分别在两端发布要互访的本地子网，确保网段不重叠，局域网网关具备经 EasyTier 节点返回的路由。详见[官方子网代理说明](https://www.easytier.cn/guide/network/point-to-networking.html)。
5. 在首页开启「双向转发」，按需开启「开机自启动」。这会允许组网侧主动连接共享子网内的设备。共享网段改变后要同步更新发布配置。

**常见问题**　转发一直等待时，检查热点是否正在共享、TUN 是否已建立，以及 `dev_name` 是否匹配。规则就绪仅代表本机规则已安装。请从两边分别访问实际监听的服务。对等节点统计依赖本机默认 RPC，单击「检查核心更新」只查询官方版本。

## 验证与回退

- **v1.0.2** 调整项目名、署名和归档资料。保留 v1.0.1 的运行脚本和官方核心。已进行浏览器界面与安装包检查。
- **v1.0.1** 在 Z Flip5 上验证了重启自启动、启停、热点子设备访问远端网页和远端主动 ping。USB 仅通过 Linux 隔离网络测试，未完成真机网页验收。

升级时安装脚本尝试在 `/data/adb/easytier-backup-时间/module.tar` 备份同 ID 模块，并保留 TOML、启动参数与同名开关。回退时停止组网、刷回之前的模块 ZIP，重启后恢复相应版本的配置并检查开关。备份含凭据，请留在本机，勿直接刷入或上传。

## 来源与许可

基于 [EasyTier v2.7.2](https://github.com/EasyTier/EasyTier/tree/v2.7.2) 的 Magisk 发布包独立维护。上游代码及修改按 [LGPL-3.0](LICENSE) 分发，附 [GPL-3.0 正文](COPYING)。[上游对应源码、构建方式和修改记录](docs/development.md)。
