#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/common.sh"
lock
touch "$RUN/stop"
stop_core
"$MODDIR/hotspot_iprule.sh" del-locked
main_route del
