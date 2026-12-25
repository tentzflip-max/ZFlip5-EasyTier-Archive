#!/system/bin/sh
MODDIR=${0%/*}
umask 077
while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 5; done
[ ! -f "$MODDIR/disable" ] || exit 0
mkdir -p "$MODDIR/run" || exit 1
rm -f "$MODDIR/run/route" "$MODDIR/run/forward" "$MODDIR/run/rules"
if [ -f "$MODDIR/config/autostart" ]; then
    rm -f "$MODDIR/run/stop"
else
    touch "$MODDIR/run/stop" || exit 1
fi
"$MODDIR/easytier_core.sh" &
"$MODDIR/hotspot_iprule.sh" add &
