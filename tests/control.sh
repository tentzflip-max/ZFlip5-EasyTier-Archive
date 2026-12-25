#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'kill "$guard" 2>/dev/null || true; if test -f "$tmp/pid"; then kill "$(cat "$tmp/pid")" 2>/dev/null || true; fi; rm -rf "$tmp"' EXIT
cp *.sh module.prop "$tmp"
cp -r config "$tmp/"
cd "$tmp"
export PATH="$tmp:$PATH"
# Use a process with a real executable identity. Stub Android tools only in this directory.
sed -i '1s|/system/bin/sh|/bin/sh|;s|/dev/net|./dev/net|g;s|sleep [0-9][0-9]*s*$|sleep .15|' *.sh
printf '#!/bin/sh\necho 1\n' > getprop
printf '#!/bin/sh\nexit 0\n' > ip
printf '#!/bin/sh\nexit 1\n' > iptables
chmod +x getprop ip iptables
cc -x c -o easytier-core - <<'C'
#include <stdio.h>
#include <string.h>
#include <unistd.h>
int main(int n,char**args){
 if(n>3 && !strcmp(args[1],"--check-config")) return fgetc(fopen(args[3],"r"))=='!';
 FILE *f=fopen("pid","w");fprintf(f,"%d",getpid());fclose(f);pause();
}
C
mkdir run
touch run/stop
./easytier_core.sh &
guard=$!
sleep .3
test "$(./webui.sh status)" = stopped
./webui.sh autostart on
./action.sh
sleep .6
test "$(./webui.sh status)" = running
first=$(cat pid)
kill "$first"
sleep .6
test "$first" != "$(cat pid)"
second=$(cat pid)
./webui.sh restart
sleep .6
test "$second" != "$(cat pid)"
./action.sh
sleep .6
test "$(./webui.sh status)" = stopped
test -f config/autostart
cp config/config.toml orig
if ./webui.sh save-and-restart IQ==; then exit 1; fi
cmp orig config/config.toml
./webui.sh save-and-restart YT0x
sleep .4
test "$(cat config/config.toml)" = a=1
test "$(./webui.sh status)" = stopped
echo Control-PASS
