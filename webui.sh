#!/system/bin/sh

MODDIR=$(CDPATH= cd "${0%/*}" 2>/dev/null && pwd -P) || {
    echo "Failed to resolve module directory" >&2
    exit 1
}
CONFIG_FILE="${MODDIR}/config/config.toml"
COMMAND_ARGS="${MODDIR}/config/command_args"
EASYTIER="${MODDIR}/easytier-core"

fail() {
    echo "$1" >&2
    exit 1
}

. "$MODDIR/common.sh"
network="$MODDIR/hotspot_iprule.sh"
is_running() {
    [ -n "$(running_pids)" ]
}

case "$1" in
    dashboard)
        is_running && echo running || echo stopped
        enabled && echo on || echo off
        [ -f "$MODDIR/config/autostart" ] && echo on || echo off
        [ -f "$MODDIR/enable_IP_rule" ] && echo on || echo off
        cat "$RUN/forward" 2>/dev/null || echo waiting
        tun=$(tun_name)
        address=""
        if [ -n "$tun" ]; then
            address=$(ip -o -4 addr show dev "$tun" | awk '$3=="inet"{split($4,a,"/");print a[1];exit}')
        fi
        echo "${address:--}"
        "$network" shared || echo unknown
        ;;
    toggle|start|stop|restart)
        lock
        op=$1
        if [ "$op" = toggle ]; then
            if is_running; then op=stop; else op=start; fi
        fi
        if [ "$op" = stop ]; then
            touch "$RUN/stop" || fail "无法保存停止标记"
            stop_core || fail "停止失败"
            "$network" del-locked || fail "规则清理失败"
            main_route del || fail "路由清理失败"
            echo "已请求停止组网"
        else
            [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] || fail "请先启用模块"
            rm -f "$RUN/stop" || fail "无法启动"
            if [ "$op" = restart ]; then stop_core || fail "重启失败"; fi
            echo "已请求启动组网，等待守护进程"
        fi ;;
    forwarding|autostart)
        lock
        flag="$MODDIR/config/autostart"
        [ "$1" != forwarding ] || flag="$MODDIR/enable_IP_rule"
        case "$2" in
            on) touch "$flag" || fail "保存失败" ;;
            off) rm -f "$flag" || fail "保存失败" ;;
            *) fail "无效设置" ;;
        esac
        if [ "$1" = forwarding ]; then "$network" locked || fail "设置已保存，规则应用失败"; fi
        echo "已保存" ;;
    logs)
        [ -f "$MODDIR/log.log" ] || { echo "暂无日志"; exit; }
        tail -n 100 "$MODDIR/log.log" | awk 'tolower($0)!~/secret|token|password|credential|private.?key|config|passwd/' ;;
    version) "$EASYTIER" --version ;;
    peers) timeout 3 "$MODDIR/easytier-cli" -o json peer ;;
    latest)
        url=https://api.github.com/repos/EasyTier/EasyTier/releases/latest
        if command -v curl >/dev/null; then
            curl -fsSL --max-time 12 "$url"
        else
            wget -q -T 12 -O - "$url"
        fi ;;
    status)
        if is_running; then
            echo "running"
        else
            echo "stopped"
        fi
        ;;
    config-mode)
        if [ -f "${COMMAND_ARGS}" ]; then
            echo "command-args"
        else
            echo "toml"
        fi
        ;;
    read-config)
        [ -f "${CONFIG_FILE}" ] || fail "Configuration file not found: ${CONFIG_FILE}"
        cat "${CONFIG_FILE}"
        ;;
    save-and-restart)
        lock
        [ -f "${COMMAND_ARGS}" ] && fail "command_args is active; config.toml would be ignored"
        [ -n "$2" ] || fail "Missing base64-encoded configuration"
        [ -x "${EASYTIER}" ] || fail "easytier-core is not executable"

        TEMP_FILE="${CONFIG_FILE}.webui.$$"
        trap 'rm -f "${TEMP_FILE}"' EXIT HUP INT TERM
        umask 077

        printf '%s' "$2" | base64 -d > "${TEMP_FILE}" \
            || fail "Failed to decode configuration"

        VALIDATION_OUTPUT=$("${EASYTIER}" --check-config -c "${TEMP_FILE}" 2>&1)
        if [ $? -ne 0 ]; then
            fail "${VALIDATION_OUTPUT:-Configuration validation failed}"
        fi

        chmod 0600 "${TEMP_FILE}"
        mv -f "${TEMP_FILE}" "${CONFIG_FILE}" \
            || fail "Failed to replace configuration"
        trap - EXIT HUP INT TERM

        RUNNING_PIDS=$(running_pids)
        for pid in ${RUNNING_PIDS}; do
            kill "${pid}" || fail "Failed to restart EasyTier"
        done
        echo "saved"
        ;;
    *)
        fail "Usage: $0 {status|config-mode|read-config|save-and-restart BASE64}"
        ;;
esac
