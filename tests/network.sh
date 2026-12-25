#!/bin/bash
# Run with unshare -Urn bash tests/network.sh
set -eu
[ "$(readlink /proc/self/ns/net)" != "$(readlink /proc/1/ns/net)" ] || exit 2
tmp=$(mktemp -d)
trap 'kill $(jobs -pr) 2>/dev/null || true; rm -rf "$tmp"' EXIT
cp common.sh hotspot_iprule.sh "$tmp/"
cd "$tmp"
mkdir run
echo 'tun_name() { echo tun0; }' >> common.sh
cat > dumpsys <<'END'
#!/bin/sh
echo 'ap0 - TetheredState - lastError = 0'
echo 'ncm0 - TetheredState - lastError = 0'
END
chmod +x dumpsys
export PATH="$tmp:$PATH"
ip link set lo up
echo 1 > /proc/sys/net/ipv4/ip_forward
iptables -P FORWARD DROP
for pair in tun0:6 ap0:43 ncm0:42; do
    dev=${pair%:*}
    n=${pair#*:}
    unshare -n sleep 90 &
    pid=$!
    sleep .2
    ns[$n]=$pid
    ip link add "$dev" type veth peer name client netns "$pid"
    ip addr add "192.168.$n.1/24" dev "$dev"
    ip link set "$dev" up
    nsenter -t "$pid" -n ip addr add "192.168.$n.2/24" dev client
    nsenter -t "$pid" -n ip link set client up
    nsenter -t "$pid" -n ip route add default via "192.168.$n.1"
    nsenter -t "$pid" -n python3 -u -c '
import socket,threading
def serve(kind):
 s=socket.socket(type=kind)
 s.bind(("",8181))
 if kind==1:s.listen()
 while True:
  if kind==1:
   c,_=s.accept()
   c.sendall(b"x"*65536)
   c.close()
  else:
   d,a=s.recvfrom(512)
   s.sendto(d,a)
threading.Thread(target=serve,args=(2,),daemon=True).start()
serve(1)' &
done
sleep .3
sh ./hotspot_iprule.sh sync
! iptables -S FORWARD | grep ET_FWD
touch enable_IP_rule
for i in 1 2 3; do sh ./hotspot_iprule.sh sync; done
test "$(iptables -S ET_FWD | grep -c '^-A')" = 4
for pair in 6:43 43:6 6:42 42:6; do
    addr=192.168.${pair#*:}.2
    run=(nsenter -t "${ns[${pair%:*}]}" -n)
    "${run[@]}" ping -W 1 -c 1 "$addr" >/dev/null
    "${run[@]}" python3 - "$addr" <<'PY'
import socket,sys
a=sys.argv[1],8181
with socket.create_connection(a,2) as s: assert len(s.makefile('rb').read())==65536
with socket.socket(type=2) as s:
 s.settimeout(2)
 s.sendto(b'ok',a)
 assert s.recv(16)==b'ok'
PY
    echo "$pair ICMP TCP UDP PASS"
done
rm enable_IP_rule
sh ./hotspot_iprule.sh sync
! iptables -S FORWARD | grep ET_FWD
test "$(iptables -S FORWARD)" = '-P FORWARD DROP'
echo cleanup-PASS
