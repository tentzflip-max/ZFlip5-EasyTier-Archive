#!/system/bin/sh
umask 077
RUN="$MODDIR/run"
mkdir -p "$RUN" || exit 1
running_pids() {
    for p in $(pidof easytier-core 2>/dev/null); do
        [ "$(readlink "/proc/$p/exe")" = "$MODDIR/easytier-core" ] && echo "$p"
    done
    return 0
}
enabled() {
    [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && [ ! -f "$RUN/stop" ]
}
try_lock() {
    if command -v flock >/dev/null; then flock -n 0 <&9; return; fi
    for bb in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox; do
        if [ -x "$bb" ]; then "$bb" flock -n 0 <&9; return; fi
    done
    return 1
}
lock() {
    exec 9>"$RUN/control.lock"
    tries=0
    until try_lock; do
        tries=$((tries+1))
        [ "$tries" -lt 8 ] || { echo '操作繁忙或缺少 flock' >&2; exit 1; }
        sleep 1
    done
}
unlock() { exec 9>&-; }
stop_core() {
    for pid in $(running_pids); do kill "$pid" || return 1; done
}
tun_name() {
    # Linux records the actual TUN device in the owning process's fdinfo.
    for pid in $(running_pids); do
        name=$(awk '$1=="iff:" {print $2;exit}' /proc/"$pid"/fdinfo/* 2>/dev/null)
        if [ -n "$name" ]; then echo "$name"; return; fi
        if [ ! -f "$MODDIR/config/command_args" ]; then
            name=$(awk -F'"' '/^[[:space:]]*dev_name[[:space:]]*=/ {print $2;exit}' "$MODDIR/config/config.toml")
            case "$name" in ''|*[!a-zA-Z0-9_.-]*) ;; *) [ ! -e "/sys/class/net/$name/tun_flags" ] || { echo "$name"; return; };; esac
        fi
        # Never infer ownership from the first VPN interface.
    done
}

# Never remove a main-table rule supplied by Android or another module.
main_route() {
    snapshot=$(ip -4 rule show) || return 1
    if [ "$1" = add ]; then
        echo "$snapshot" | grep -qE '^[0-9]+:[[:space:]]+from all lookup main$' && return 0
        echo "$snapshot" | grep -q '^10900:' && return 1
        ip -4 rule add pref 10900 from all lookup main || return 1
        touch "$RUN/route"
    elif [ -f "$RUN/route" ]; then
        if echo "$snapshot" | grep -qE '^10900:[[:space:]]+from all lookup main$'; then
            ip -4 rule del pref 10900 from all lookup main || return 1
        fi
        rm -f "$RUN/route"
    fi
}
