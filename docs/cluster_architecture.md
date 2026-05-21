# Cluster Architecture Overview

This document provides a high-level overview of the Proxmox VE and Ceph cluster `proxmox`.

## 1. Node Topology
The cluster consists of five identical (or similarly configured) nodes:

| Hostname | Management IP | Ceph/Cluster IP | Roles |
| :--- | :--- | :--- | :--- |
| **pve0** | 192.168.1.80 | 10.10.10.80 | PVE, Ceph Mon, Mgr, OSD.0 |
| **pve1** | 192.168.1.81 | 10.10.10.81 | PVE, Ceph Mon, OSD.1 |
| **pve2** | 192.168.1.82 | 10.10.10.82 | PVE, Ceph Mon, OSD.2 |
| **pve3** | 192.168.1.83 | 10.10.10.83 | PVE, Ceph Mon, OSD.3 |
| **pve4** | 192.168.1.84 | 10.10.10.84 | PVE, Ceph Mon, OSD.4 |

## 2. Networking Logic
The cluster utilizes two distinct IP ranges, though they are physically linked to different adapter types:

- **Management/Corosync Network (`192.168.1.0/24`)**: Used for the Proxmox Web GUI, SSH, and Corosync cluster communication. Delivered via onboard Intel `eno1` interfaces.
- **Ceph Public/Cluster Network (`10.10.10.0/24`)**: Used for all Ceph OSD traffic and heartbeats. Delivered via USB-to-Ethernet adapters (`r8152` driver).

> [!WARNING]
> The use of USB Ethernet for the Ceph backbone is a significant bottleneck and a point of instability (carrier flapping) in this architecture.

## 3. Storage Configuration
### Local Storage
- **Boot Drive**: ~240GB SSD (SATA) hosting the Proxmox OS and `local-lvm` thin pool.
- **OSD Drive**: 512GB **Fanxiang S501Q** NVMe drive dedicated to Ceph.

### Ceph Tier (`pool01`)
- **Redundancy**: 3x Replication (Size: 3, Min Size: 2).
- **Placement Groups (PGs)**: 32 PGs for `pool01`.
- **Fault Domain**: Host-level (Ceph ensures copies are placed on different physical servers).

## 4. Quorum and High Availability
- **Proxmox (Corosync)**: Requires 3/5 nodes to be online to maintain a quorate cluster and allow VM management.
- **Ceph (Monitor)**: Requires 3/5 monitors to be online for the storage cluster to be accessible. Current leader: `pve4`.
