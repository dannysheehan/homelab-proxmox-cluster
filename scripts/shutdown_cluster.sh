#!/bin/bash
# shutdown_cluster.sh

echo "--- Setting Ceph Maintenance Flags ---"
for flag in noout nobackfill norecover norebalance; do 
    ceph osd set $flag
done

echo "--- Shutting Down Nodes ---"
# Secondary nodes
for i in 1 2 3; do
    echo "Powering off pve$i..."
    ssh -o BatchMode=yes root@pve$i.home.ftmon.org "poweroff" &
done

# Monitor Leader and local node
echo "Powering off pve4 (Leader)..."
ssh -o BatchMode=yes root@pve4.home.ftmon.org "poweroff" &

sleep 5
echo "Powering off pve0 (Local)..."
poweroff
