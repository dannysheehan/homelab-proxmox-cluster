# Operational Guide: Ceph Recovery Runbook

This runbook documents storage and Ceph incidents, root cause analysis, and recovery steps.

## 1. Incident Summary
**May 2026 symptoms**:
- Ceph Health: `HEALTH_ERR`.
- Error Messages: `1/5 mons down`, `61 scrub errors`, `20 pgs inconsistent`.
- Performance: Slow I/O and high latency alerts.

**June 2026 symptoms**:
- Proxmox cluster quorum was healthy across all five nodes.
- Ceph commands such as `ceph mon stat` and `ceph health` hung or timed out.
- Only one monitor was running initially; other monitors failed to bind to `10.10.10.x`.
- All OSDs were failed because they could not fetch monitor config.

## 2. Root Cause Analysis (RCA)
The incident was caused by a combination of two factors:

1. **Simultaneous Hardware Degradation**: The Fanxiang S501Q NVMe drives on multiple nodes began failing concurrently, reporting `critical medium errors` (unreadable sectors).
2. **Network Instability**: The USB Ethernet adapters used for Ceph traffic experienced "carrier flaps," leading to OSD heartbeat timeouts and contributing to data inconsistency during write/sync operations.

The June 2026 restart issue had a specific additional network root cause:

3. **Realtek USB Adapter Storage Mode**: On `pve0`, `pve1`, `pve2`, and `pve4`, the Realtek USB Ceph NICs booted as `0bda:8151` USB mass-storage devices instead of Ethernet devices. Only `pve3` initially had its `10.10.10.83` interface up. Ceph monitors on the affected nodes failed with:

```text
unable to bind monitor to [v2:10.10.10.x:3300/0,v1:10.10.10.x:6789/0]
```

The immediate fix was to switch the adapters to Ethernet mode (`0bda:8156`) using `usb_modeswitch`, bring up the configured `enx...` interfaces, then restart Ceph daemons.

## 3. Recovery Procedure (Step-by-Step)

### Phase 1: Service Restoration
If a monitor or OSD is down, prioritize bringing the services back to maintain quorum.
```bash
# Check service status
systemctl status ceph-mon@<hostname>

# Enable and start monitor
systemctl enable --now ceph-mon@<hostname>
```

### Phase 1A: Check Ceph Network Interfaces
Before restarting Ceph, confirm every node has its `10.10.10.x` Ceph interface.

```bash
ansible proxmox_nodes -m shell -a 'hostname; ip -br addr; for ip in 10.10.10.80 10.10.10.81 10.10.10.82 10.10.10.83 10.10.10.84; do ping -c1 -W1 $ip >/dev/null 2>&1; echo $ip:$?; done'
```

If Realtek adapters are stuck in storage mode, install and run the persistent recovery service:

```bash
ansible-playbook playbooks/install_realtek_usb_ceph_fix.yml
```

The manual switch command used during June 2026 recovery was:

```bash
usb_modeswitch -v 0bda -p 8151 -V 0bda -P 8152 -M 555342430860d9a9c0000000800006e0000000000000000000000000000000
```

After switching, bring up the configured interface:

```bash
ifup <enx-interface>
ip link set <enx-interface> up
```

Then restart Ceph services:

```bash
systemctl reset-failed 'ceph-*'
systemctl start ceph-mon.target ceph-mgr.target ceph-osd.target
```

### Phase 2: Identifying Data Damage
Use Ceph tools to locate which Placement Groups (PGs) are failing.
```bash
# List only inconsistent PGs
ceph pg ls inconsistent

# Get detailed error descriptions
ceph health detail
```

### Phase 3: Triggering Repairs
Instruct Ceph to attempt a repair. This will force a re-read from all replicas to fix the inconsistency.
```bash
# Repair a specific PG
ceph pg repair <pgid>
```

### Phase 4: Monitoring
Watch the logs in real-time to see if hardware errors prevent the repair.
```bash
# Monitor Ceph events
ceph -w

# Monitor kernel for disk errors
dmesg -w | grep -iE "nvme|error"
```

## 4. Preventive Maintenance (The "Training" Part)
To prevent a recurrence, the following infrastructure changes are required:
1. **Hardware Selection**: Avoid consumer-grade "budget" NVMe drives for Ceph OSDs. Use enterprise drives with better error handling and endurance.
2. **Interface Stability**: Replace USB-based Ethernet for the Ceph backplane with PCIe or integrated NICs. While USB remains in use, keep `realtek-usb-lan-recover.service` enabled on every node.
3. **Scrub Scheduling**: Ensure deep scrubs are running regularly to catch "silent" corruption early, before multiple replicas fail.
4. **Architecture Direction**: Plan migration to local per-node ZFS on NVMe with scheduled replication/backups. This reduces Ceph write amplification and removes dependency on the USB Ceph network for VM disk I/O.
