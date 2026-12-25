#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/common.sh"
ipt() { iptables -w 3 "$@"; }
clear_rules() {
    for spec in 'filter FORWARD ET_FWD' 'nat POSTROUTING ET_NAT'; do
        set -- $spec
        while ipt -t "$1" -C "$2" -j "$3" 2>/dev/null; do
            ipt -t "$1" -D "$2" -j "$3" || return 1
        done
        if ipt -t "$1" -S "$3" >/dev/null 2>&1; then
            ipt -t "$1" -F "$3" && ipt -t "$1" -X "$3" || return 1
        fi
    done
    rm -f "$RUN/rules"
}
shared() {
    # Stream dumpsys, never pass the entire Android log as a shell argument.
    ( dumpsys tethering && echo __done__ ) | awk '
        / - TetheredState - lastError = 0/ && $1~/^(ap|swlan|softap|wlan|p2p-wlan|rndis|ncm|usb)[a-zA-Z0-9_-]*$/ {print $1}
        /^__done__$/ {ok=1} END {exit !ok}'
}
rules() {
    while read -r dev net; do
        [ -n "$net" ] || continue
        ipt -t nat "$1" ET_NAT -s "$net" -o "$tun" -j MASQUERADE &&
        ipt "$1" ET_FWD -s "$net" -i "$dev" -o "$tun" -m state --state NEW,ESTABLISHED,RELATED -j ACCEPT &&
        ipt "$1" ET_FWD -d "$net" -i "$tun" -o "$dev" -m state --state NEW,ESTABLISHED,RELATED -j ACCEPT || return 1
    done < "$RUN/desired"
}
sync_rules() {
    if ! enabled || [ ! -f "$MODDIR/enable_IP_rule" ]; then
        clear_rules && echo off
        return
    fi
    tun=$(tun_name)
    if [ -z "$tun" ] || ! ip -4 -o addr show dev "$tun" | grep -q ' inet '; then
        clear_rules && echo waiting
        return
    fi
    devices=$(shared) || return 1
    : > "$RUN/desired"
    for dev in $devices; do
        ip -4 -o addr show dev "$dev" scope global | awk -v d="$dev" '$3=="inet" {print d,$4;exit}' >> "$RUN/desired"
    done
    if [ ! -s "$RUN/desired" ]; then clear_rules && echo waiting; return; fi
    if cmp -s "$RUN/desired" "$RUN/rules" &&
        ipt -C FORWARD -j ET_FWD && ipt -t nat -C POSTROUTING -j ET_NAT && rules -C; then
        echo ready
        return
    fi
    clear_rules && ipt -N ET_FWD && ipt -t nat -N ET_NAT &&
        rules -A && ipt -t nat -I POSTROUTING 1 -j ET_NAT &&
        ipt -I FORWARD 1 -j ET_FWD && cp "$RUN/desired" "$RUN/rules" && echo ready
}
refresh() {
    state=$(sync_rules) || state=error
    echo "$state" > "$RUN/forward"
    [ "$state" != error ]
}
case "$1" in
    add)
        "$0" sync
        ip monitor link addr | while read -r event; do
            [ -f "$MODDIR/enable_IP_rule" ] && "$0" sync
        done ;;
    sync) lock; refresh ;;
    locked) refresh ;;
    del-locked) clear_rules && echo off > "$RUN/forward" ;;
    shared) shared ;;
    *) exit 2 ;;
esac
