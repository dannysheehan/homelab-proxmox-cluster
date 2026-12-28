#!/bin/bash
# shutdown_cluster.sh

set -u

CEPH_TIMEOUT="${CEPH_TIMEOUT:-20}"
DOMAIN="${DOMAIN:-home.ftmon.org}"
ADMIN_HOST="${ADMIN_HOST:-pve0}"
NODES=(pve0 pve1 pve2 pve3 pve4)
LOCAL_SHORT="$(hostname -s)"

if [ "$ADMIN_HOST" = "pve0" ] && [ "$LOCAL_SHORT" != "pve" ] && [ "$LOCAL_SHORT" != "pve0" ]; then
    echo "This script is expected to run on pve0, whose local hostname is usually 'pve'."
    echo "Current local hostname is '${LOCAL_SHORT}'. Refusing to power off the local machine."
    exit 1
fi

run_ceph() {
    timeout "${CEPH_TIMEOUT}s" ceph "$@"
}

detect_leader_host() {
    run_ceph quorum_status -f json | python3 -c '
import json
import sys

data = json.load(sys.stdin)
leader = data.get("quorum_leader_name")
if not leader:
    leader_rank = data.get("quorum_leader")
    for mon in data.get("monmap", {}).get("mons", []):
        if mon.get("rank") == leader_rank:
            leader = mon.get("name")
            break
if not leader:
    raise SystemExit("Unable to determine Ceph monitor leader")
print("pve0" if leader == "pve" else leader)
'
}

poweroff_remote() {
    node="$1"
    echo "Powering off ${node}..."
    ssh -o BatchMode=yes "root@${node}.${DOMAIN}" "poweroff" &
}

echo "--- Detecting Ceph Monitor Leader ---"
if ! LEADER_HOST="$(detect_leader_host)"; then
    echo "Unable to detect Ceph monitor leader within ${CEPH_TIMEOUT}s."
    echo "Refusing to shut down because the safe shutdown order is unknown."
    exit 1
fi
echo "Current Ceph monitor leader: ${LEADER_HOST}"

echo "--- Setting Ceph Maintenance Flags ---"
for flag in noout nobackfill norecover norebalance; do 
    run_ceph osd set "$flag"
done

echo "--- Shutting Down Nodes ---"
for node in "${NODES[@]}"; do
    if [ "$node" != "$ADMIN_HOST" ] && [ "$node" != "$LEADER_HOST" ]; then
        poweroff_remote "$node"
        sleep 5
    fi
done

if [ "$LEADER_HOST" != "$ADMIN_HOST" ]; then
    echo "Powering off ${LEADER_HOST} (current Ceph monitor leader)..."
    ssh -o BatchMode=yes "root@${LEADER_HOST}.${DOMAIN}" "poweroff" &
    sleep 5
else
    echo "Current Ceph monitor leader is ${ADMIN_HOST}; it will power off last."
fi

echo "Powering off ${ADMIN_HOST} (admin/local node)..."
poweroff
