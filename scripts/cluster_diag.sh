#!/bin/bash
echo "=== Host: $(hostname) ==="
echo "--- Uptime ---"
uptime
echo "--- Proxmox Cluster Status ---"
pvecm status | grep -E "Quorate|Nodes"
echo "--- Ceph Services ---"
systemctl list-units "ceph-*" --state=active,failed,inactive --no-pager
echo "--- Network Errors ---"
ip -s link | grep -A 1 "RX:\|TX:" | grep -v "bytes"
echo "--- Recent Kernel Errors ---"
dmesg | tail -n 20
echo "--- Recent Journal Errors (Ceph/PVE) ---"
journalctl -u ceph-* -u pve* -n 20 --no-pager
