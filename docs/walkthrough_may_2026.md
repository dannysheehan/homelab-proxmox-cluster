# Post-Incident Walkthrough

This document summarizes the actions taken to diagnose and stabilize the Proxmox/Ceph cluster.

## Actions Taken

### 1. Initial Assessment
- **Cluster Connectivity**: Verified SSH access to all nodes (`pve0-pve4`).
- **Service Status**: Identified that `mon.pve4` was down and out of quorum.
- **Health Audit**: Discovered `HEALTH_ERR` with multiple PG inconsistencies and slow OSD heartbeats.

### 2. Deep Diagnosis
- **Hardware Analysis**: Ran `smartctl` on all nodes. Discovered that all nodes use **Fanxiang S501Q** NVMe drives, which are reporting "critical medium errors" (unreadable sectors).
- **Network Analysis**: Identified that the Ceph network is running on **USB Ethernet adapters** (`r8152`), which are experiencing carrier flaps under load.
- **Log Review**: Found corresponding `EIO` errors in `dmesg` and Ceph logs, explaining the PG inconsistencies.

### 3. Stabilization Steps
- **Monitor Restoration**: Successfully enabled and started the `ceph-mon@pve4` service, restoring full monitor quorum.
- **Repair Initiation**: Triggered `ceph pg repair` for all identified inconsistent PGs.
- **Documentation**: Created an Architecture Overview and an Operational Runbook for future reference.

## Current Status
- **Monitor Quorum**: 5/5 nodes (Leader: `pve4`).
- **OSD Status**: 5/5 up and in.
- **Data Integrity**: **23 PGs inconsistent**. The number increased slightly as the repair-scrub discovered more bad sectors.

## Next Steps for the User
1. **Monitor Progress**: Allow the deep scrubs to continue. Some PGs will repair, others may require hardware replacement if the data is unreadable.
2. **Hardware Replacement**: Plan to replace the Fanxiang drives with enterprise-grade NVMe disks.
3. **Network Upgrade**: Transition the Ceph network away from USB adapters to integrated or PCIe NICs.
