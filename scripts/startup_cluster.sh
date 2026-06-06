#!/bin/bash
# startup_cluster.sh

set -u

CEPH_TIMEOUT="${CEPH_TIMEOUT:-20}"

run_ceph() {
    timeout "${CEPH_TIMEOUT}s" ceph "$@"
}

echo "--- Verifying Ceph Quorum ---"
if ! run_ceph mon stat; then
    echo ""
    echo "Ceph monitor status failed or timed out after ${CEPH_TIMEOUT}s."
    echo "Do not unset maintenance flags until Ceph monitors are reachable."
    exit 1
fi

echo ""
echo "--- Unsetting Ceph Maintenance Flags ---"
for flag in noout nobackfill norecover norebalance; do 
    run_ceph osd unset "$flag"
done

echo ""
echo "--- Final Health Check ---"
run_ceph health
