#!/bin/bash
# check_ceph_health.sh - Quick Ceph status check

set -u

CEPH_TIMEOUT="${CEPH_TIMEOUT:-20}"

run_ceph() {
    timeout "${CEPH_TIMEOUT}s" ceph "$@"
}

echo "--- Ceph Health Status ---"
if ! run_ceph health; then
    echo ""
    echo "Ceph health check failed or timed out after ${CEPH_TIMEOUT}s."
    echo "If the Ceph cluster is intentionally shut down, this is expected."
    exit 1
fi

echo ""
echo "--- Detailed Health ---"
run_ceph health detail

echo ""
echo "--- Inconsistent Placement Groups (PGs) ---"
INCONSISTENT=$(run_ceph pg ls inconsistent | wc -l)
if [ "$INCONSISTENT" -eq "0" ]; then
    echo "✅ No inconsistent PGs found."
else
    echo "❌ $INCONSISTENT inconsistent PGs found!"
    run_ceph pg ls inconsistent
fi

echo ""
echo "--- OSD Status ---"
run_ceph osd status
