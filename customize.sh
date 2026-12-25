SKIPMOUNT=true
[ "$ARCH" = arm64 ] || abort "仅支持 ARM64"
old=/data/adb/modules/easytier_magisk
# Preserve user input, never import logs, runtime state or executables.
if [ "$old" != "$MODPATH" ]; then
  for item in config/config.toml config/command_args config/autostart enable_IP_rule; do
    if [ -f "$old/$item" ]; then
      cp "$old/$item" "$MODPATH/$item" || abort "无法保留 $item"
    fi
  done
fi
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm_recursive "$MODPATH/config" 0 0 0700 0600
for file in "$MODPATH"/*.sh "$MODPATH"/easytier-*; do
  set_perm "$file" 0 0 0755
done
ui_print "重启后打开 WebUI 配置。执行按钮切换组网。"
ui_print "首次安装默认关闭自启动和双向转发。"
