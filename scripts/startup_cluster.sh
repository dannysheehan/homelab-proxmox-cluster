#!/bin/bash
# startup_cluster.sh

echo "--- Verifying Ceph Quorum ---"
ceph mon stat

echo ""
echo "--- Unsetting Ceph Maintenance Flags ---"
for flag in noout nobackfill norecover norebalance; do 
    ceph osd unset $flag
done

echo ""
echo "--- Final Health Check ---"
ceph health
