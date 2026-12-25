# EasyTier Module 1.0.1

基于 EasyTier v2.7.2 官方 Easytier-Magisk-v2.7.2.zip，SHA256 为
7e63946dc879f551846a6d9bce3b9b6f31a0f0e311aee38aba213004510aa69d。
官方项目 https://github.com/EasyTier/EasyTier/tree/v2.7.2 ，保留原二进制及 Vue/WASM 资源。移动界面位于 webroot，控制入口为 webui.sh。包内不挂载 system 目录。

## 使用

使用 KernelSU 在 ARM64 设备安装模块 ZIP，重启后进入 WebUI。已有同 ID 安装会备份到 /data/adb/easytier-backup-时间/module.tar，保留原 TOML、command_args 及同名开关。需要回退时先停用当前模块，刷回之前的 ZIP，恢复备份中的配置并重启。请妥善保管和按需清理含凭据的备份。

全新安装先在配置页填写网络身份、节点和地址。首次安装自启动和双向转发默认关闭。执行按钮切换组网，启动和重启由官方守护响应，可能需要约 10 秒。启用双向转发前检查 TUN、proxy_forward_by_system 和两端子网发布、回程路由。若系统不支持读取 TUN 的 fdinfo，请显式指定 dev_name。command_args 优先，使用时不能从表单保存。CLI 节点统计依赖默认本地 RPC。检查更新仅显示稳定版本。

## 构建和测试

在当前 Git 仓库运行以下命令。需要 Python 3.9+、Git、Bash、C 编译器、iproute2、iptables、util-linux。UI 使用 Node 22+、playwright-core 和 Chromium，CHROME 指向浏览器路径，NODE_PATH 指向工具的 node_modules。源码 ZIP 解压后可用官方 ZIP 初始化 Git 基线，覆盖源码再提交并打包。

```sh
bash tests/control.sh
unshare -Urn bash tests/network.sh
node tests/ui.cjs
python3 package.py
```

构建输出到工作区 build。测试使用进程替身、隔离网络和模拟 KernelSU 桥。真机验收需验证重启、自启动、双向访问、共享切换、代理共存及长时运行。

## 来源和修改

这是独立维护的定制模块。上游 [EasyTier v2.7.2](https://github.com/EasyTier/EasyTier/tree/v2.7.2) 使用 [LGPL-3.0](LICENSE)。仓库以该版本官方 Magisk 发布包为基线，原始构建源码见[上游模块](https://github.com/EasyTier/EasyTier/tree/v2.7.2/easytier-contrib/easytier-magisk)和[配置生成器](https://github.com/EasyTier/EasyTier/tree/v2.7.2/easytier-web/config-generator)。

2026-12-26 的定制修改包括 IPv4 双向转发、共享接口识别、独立启停与自启动、安装备份、WebUI 导航和外观，以及 Android mksh 锁兼容性修复。可使用 `git diff upstream...main` 查看基线以来的修改。使用完整历史克隆构建，安装包和校验文件通过 Releases 分发。
