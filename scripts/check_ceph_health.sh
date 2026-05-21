#!/bin/bash
# check_ceph_health.sh - Quick Ceph status check

echo "--- Ceph Health Status ---"
ceph health

echo ""
echo "--- Detailed Health ---"
ceph health detail

echo ""
echo "--- Inconsistent Placement Groups (PGs) ---"
INCONSISTENT=$(ceph pg ls inconsistent | wc -l)
if [ "$INCONSISTENT" -eq "0" ]; then
    echo "✅ No inconsistent PGs found."
else
    echo "❌ $INCONSISTENT inconsistent PGs found!"
    ceph pg ls inconsistent
fi

echo ""
echo "--- OSD Status ---"
ceph osd status
