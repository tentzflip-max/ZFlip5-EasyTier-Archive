#!/system/bin/sh

MODDIR=${0%/*}
CONFIG_FILE="${MODDIR}/config/config.toml"
COMMAND_ARGS="${MODDIR}/config/command_args"
LOG_FILE="${MODDIR}/log.log"
MODULE_PROP="${MODDIR}/module.prop"
EASYTIER="${MODDIR}/easytier-core"

# 处理获取到的设备型号中可能出现的空格
BRAND=$(getprop ro.product.brand | tr ' ' '-')
MODEL=$(getprop ro.product.model | tr ' ' '-')
DEVICE_HOSTNAME="${BRAND}-${MODEL}"
REDIR_STATUS=""

# 更新 module.prop 文件中的 description
update_module_description() {
    local status_message=$1
    # 检查 module.prop 文件存在且 description 发生变化了再写入
    if [ -f "${MODULE_PROP}" ]; then
        local current_desc=$(grep "^description=" "${MODULE_PROP}")
        local new_desc="description=[状态] ${status_message}"
        if [ "${current_desc}" != "${new_desc}" ]; then
            sed -i "s#^description=.*#${new_desc}#" "${MODULE_PROP}"
        fi
    fi
}

# 检查并初始化 TUN 设备
if [ ! -e /dev/net/tun ]; then
    if [ ! -d /dev/net ]; then
        mkdir -p /dev/net
    fi

    ln -s /dev/tun /dev/net/tun
fi

. "$MODDIR/common.sh"
network() { "$MODDIR/hotspot_iprule.sh" locked; }
while true; do
    # Acquire in a subshell so a busy UI cannot terminate the guard.
    exec 9>"$RUN/control.lock"
    if ! flock -n 9; then unlock; sleep 1; continue; fi
    # 获取子网转发激活状态
    if [ -f "${MODDIR}/enable_IP_rule" ]; then
        REDIR_STATUS="转发已开启"
    else
        REDIR_STATUS="转发已禁用"
    fi

    if ! enabled; then
        update_module_description "已停止 | ${REDIR_STATUS}"
        stop_core
        [ "$(cat "$RUN/forward" 2>/dev/null)" = off ] || network
        unlock
        sleep 3
        continue
    fi
    if [ -n "$(running_pids)" ]; then
        update_module_description "运行中 | ${REDIR_STATUS}"
        [ ! -f "$MODDIR/enable_IP_rule" ] || network
        unlock
        sleep 10
        continue
    fi
    network
    # 检查配置文件是否存在
    if [ ! -f "${CONFIG_FILE}" ] && [ ! -f "${COMMAND_ARGS}" ]; then
        update_module_description "缺少配置文件或启动参数文件"
        unlock
        sleep 10s
        continue
    fi

    # 如果 config 目录下存在 command_args 文件，则读取其中的内容作为启动参数
    if [ -f "${COMMAND_ARGS}" ]; then
        # 启动参数模式
        CMD_CONTENT=$(tr '\r\n' ' ' < "${COMMAND_ARGS}")

        if echo "${CMD_CONTENT}" | grep -q "\-\-hostname"; then
            FINAL_ARGS="${CMD_CONTENT}"
        else
            FINAL_ARGS="${CMD_CONTENT} --hostname ${DEVICE_HOSTNAME}"
        fi

        TZ=Asia/Shanghai "${EASYTIER}" ${FINAL_ARGS} 9>&- > "${LOG_FILE}" 2>&1 &
        STR_MODE="启动参数模式"

        # 否则读取 config.toml 的内容作为启动参数
    else
        # 配置文件模式
        if grep -q "^[[:space:]]*hostname[[:space:]]*=" "${CONFIG_FILE}"; then
            TZ=Asia/Shanghai "${EASYTIER}" -c "${CONFIG_FILE}" 9>&- > "${LOG_FILE}" 2>&1 &
        else
            TZ=Asia/Shanghai "${EASYTIER}" -c "${CONFIG_FILE}" --hostname "${DEVICE_HOSTNAME}" 9>&- > "${LOG_FILE}" 2>&1 &
        fi

        STR_MODE="配置文件模式"
    fi

    # 等待进程启动
    unlock
    sleep 3
    exec 9>"$RUN/control.lock"
    if ! flock -n 9; then unlock; continue; fi
    if ! enabled; then unlock; continue; fi

    # 启动后的扫尾工作
    if [ -n "$(running_pids)" ]; then

        if ! ip rule show | grep -qE '^[0-9]+:[[:space:]]+from all lookup main$'; then
            ip rule add from all lookup main
        fi

        update_module_description "主程序正在运行（${STR_MODE}）| ${REDIR_STATUS}"
    else
        update_module_description "主程序启动失败，请检查配置文件或启动参数"
    fi

    network
    unlock
    sleep 7
done
