# Operational Guide: Ceph Recovery Runbook

This runbook documents the May 2026 storage incident, the root cause analysis, and the recovery steps for future training.

## 1. Incident Summary
**Symptoms**:
- Ceph Health: `HEALTH_ERR`.
- Error Messages: `1/5 mons down`, `61 scrub errors`, `20 pgs inconsistent`.
- Performance: Slow I/O and high latency alerts.

## 2. Root Cause Analysis (RCA)
The incident was caused by a combination of two factors:

1. **Simultaneous Hardware Degradation**: The Fanxiang S501Q NVMe drives on multiple nodes began failing concurrently, reporting `critical medium errors` (unreadable sectors).
2. **Network Instability**: The USB Ethernet adapters used for Ceph traffic experienced "carrier flaps," leading to OSD heartbeat timeouts and contributing to data inconsistency during write/sync operations.

## 3. Recovery Procedure (Step-by-Step)

### Phase 1: Service Restoration
If a monitor or OSD is down, prioritize bringing the services back to maintain quorum.
```bash
# Check service status
systemctl status ceph-mon@<hostname>

# Enable and start monitor
systemctl enable --now ceph-mon@<hostname>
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
2. **Interface Stability**: Replace USB-based Ethernet for the Ceph backplane with PCIe or integrated NICs. Ceph is extremely sensitive to micro-interruptions in networking.
3. **Scrub Scheduling**: Ensure deep scrubs are running regularly to catch "silent" corruption early, before multiple replicas fail.
