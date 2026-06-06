# Local NVMe ZFS Migration Plan

This document captures the next planned architecture direction: migrate away from Ceph OSDs on the Fanxiang NVMe drives and toward per-node local NVMe ZFS storage with scheduled replication and backups.

## 1. Motivation

The current Ceph cluster is operational, but it is not a good long-term fit for this hardware:

- The Ceph network depends on Realtek USB adapters, which have shown both carrier instability and a storage-mode boot issue.
- The Fanxiang S501Q NVMe drives all pass SMART, but all have non-zero media/data integrity errors.
- Ceph's replication, BlueStore metadata, recovery/backfill, and scrub behavior create more write pressure than local storage.
- Ceph adds operational complexity that is not justified if the primary goal is a reliable homelab VM platform.

## 2. Target Architecture

Each Proxmox node should use its local NVMe as a local ZFS pool.

Expected model:

```text
pve0: local NVMe ZFS pool
pve1: local NVMe ZFS pool
pve2: local NVMe ZFS pool
pve3: local NVMe ZFS pool
pve4: local NVMe ZFS pool
```

Resilience should come from:

- Proxmox scheduled storage replication for selected VMs.
- Proxmox Backup Server or scheduled backups for durable recovery.
- Application-level replication where appropriate.

This is not the same as Ceph HA. VM storage is local to a node, and failover requires restoring or starting a replicated copy.

## 3. ZFS Advantages

ZFS is worth considering over plain LVM-thin because it provides:

- Checksumming and corruption detection.
- Snapshots.
- Compression, typically `lz4`.
- Scrubs.
- Clear pool health reporting through `zpool status`.
- Native support for Proxmox storage replication.

Single-disk ZFS can detect corruption but cannot repair it locally. Repair requires a good replica, backup, or application-level copy.

## 4. ZFS Tradeoffs

Compared with local LVM-thin:

- ZFS has more write amplification.
- ZFS benefits from RAM, though single local NVMe pools should be manageable on these 16 GB nodes.
- ZFS needs regular monitoring and scrubs.
- The current Fanxiang drives already have media errors, so ZFS improves detection but does not make the drives enterprise-grade.

If the only priority were minimum writes, LVM-thin would be lighter. If the priority is integrity, snapshots, and Proxmox replication, ZFS is the stronger choice.

## 5. Proposed Migration Sequence

Do not convert all nodes at once. Migrate one node at a time.

1. Inventory all VMs and CTs:
   ```bash
   qm list
   pct list
   pvesm status
   ```

2. Confirm Ceph is healthy:
   ```bash
   ceph -s
   ceph osd tree
   ```

3. Choose the first pilot node. Prefer a node with few or movable workloads.

4. Move or back up workloads from that node.

5. Remove the node's OSD cleanly from Ceph.

6. Wipe the NVMe only after Ceph data safety is confirmed.

7. Create a local ZFS pool on the NVMe.

8. Add the ZFS pool as Proxmox storage.

9. Move a non-critical VM/CT to the new storage and validate:
   - boot
   - snapshots
   - backup
   - replication
   - restore

10. Repeat for the next node after the pilot is proven.

## 6. Decisions Still Needed

- Pool name convention, for example `nvme-zfs` or `local-zfs`.
- Whether to use a whole-disk pool or partitioned layout.
- Compression setting. Default recommendation: `compression=lz4`.
- VM replication intervals, for example 5, 15, or 30 minutes.
- Backup destination and retention policy.
- Which VMs need replication and which only need backup.
- Replacement plan for the highest-risk NVMe drives.

## 7. Current Risk Notes

NVMe replacement priority from the June 2026 audit:

1. `pve1` / `osd.1` / `FXS501Q240420303`: highest media error count.
2. `pve3` / `osd.3` / `FXS501Q240420284`: highest media error count.
3. `pve4` / `osd.4` / `FXS501Q240420410`: next highest.
4. `pve2` / `osd.2` / `FXS501Q240420264`: monitor.
5. `pve0` / `osd.0` / `FXS501Q240420210`: monitor, but has highest wear.

Boot SSDs on `pve2` and `pve3` also need attention because Ceph device health reported approximately 91-92% wear.
