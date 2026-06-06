# Storage Strategy Analysis: Ceph vs. Alternatives

This document explores why Ceph struggled in this specific hardware environment and analyzes the alternatives for future lab iterations. As of June 2026, the recommended direction is to plan a migration from Ceph OSDs to local per-node NVMe ZFS pools with scheduled replication and backups.

## 1. The Challenge: Ceph on "Budget" Hardware
Ceph is an enterprise-grade storage solution that assumes enterprise-grade infrastructure. In this lab, it encountered two critical "weak links":

1.  **USB Ethernet Interconnect**: Ceph requires low latency and reliable links. The Realtek USB adapters have shown both carrier instability and a boot mode issue where they appear as USB mass-storage devices (`0bda:8151`) instead of Ethernet NICs (`0bda:8156`). When this happens, Ceph monitors cannot bind to their configured `10.10.10.x` addresses.
2.  **Consumer NVMe OSDs**: Ceph writes metadata, BlueStore data, recovery traffic, scrub traffic, and replicated VM writes. Budget drives like the Fanxiang S501Q can pass SMART while still accumulating NVMe media/data integrity errors.
3.  **Write Amplification**: With Ceph replication size 3, VM writes are replicated across three OSDs plus Ceph metadata and recovery overhead. This is materially more write pressure than local storage.

---

## 2. Comparison of Strategies

| Strategy | Speed | High Availability (HA) | Reliability (on this HW) | Complexity | Write Pressure |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Ceph** | Medium | Yes, automatic | Low on this hardware | High | Highest |
| **NFS (NAS)** | Low on 1GbE | Depends on NAS | Medium | Low | Low/medium |
| **Local LVM-thin NVMe** | High | No | Medium/high | Low | Lowest |
| **Local ZFS NVMe + Replication** | High | Partial, manual failover with RPO | Medium/high | Medium | Low/medium |

---

## 3. Analysis of Alternatives

### **Local Storage (The "Performance" Choice)**
- **Pros**: Zero network overhead. Maximum NVMe speed (3GB/s+). Simple to set up.
- **Cons**: No "shared" pool. If a node fails, the VM is unreachable until the node is fixed or data is restored from backup.
- **Best for**: Non-critical services, high-performance databases, or transient build agents.

### **Local LVM-thin (The "Lowest Write Pressure" Choice)**
- **Pros**: Simple, fast, and low overhead. It avoids distributed-storage recovery and scrub churn.
- **Cons**: No end-to-end checksumming, no built-in corruption detection, and no native Proxmox storage replication.
- **Best for**: Workloads where backups are the main recovery mechanism and minimum write amplification is the priority.

### **Local ZFS (The "Integrity and Replication" Choice)**
- **Pros**: Checksums, snapshots, compression, scrubs, clear pool health reporting, and native Proxmox storage replication support.
- **Cons**: More write amplification than LVM-thin, and a single-disk ZFS pool can detect corruption but cannot repair it locally.
- **Best for**: Per-node VM storage where replication/backups provide resilience and ZFS snapshots/integrity are valuable.

### **NFS / Shared Storage (The "Management" Choice)**
- **Pros**: Centralized backups. Easy to move VMs between nodes (vMotion).
- **Cons**: The network becomes a massive bottleneck. On 1GbE, you are capped at ~110MB/s, which wastes the potential of your NVMe drives.
- **Best for**: ISO images, templates, and slow-moving "bulk" data.

### **The Recommended "Sweet Spot": Local ZFS + Replication**
For a lab with your hardware, **ZFS Replication** is often superior to Ceph:
1.  Use the NVMe drives as local ZFS pools on each node.
2.  Set up Proxmox **Storage Replication** to "sync" the VM data to another node every 5 or 15 minutes.
3.  Use Proxmox Backup Server or scheduled backups for durable recovery.
4.  **Result**: If a node dies, you have a copy of selected VM data on another node that is at most the replication interval old. Runtime storage stays local and avoids Ceph's constant distributed write pressure.

---

## 4. Final Recommendation
Given the current Realtek USB Ceph network and Fanxiang NVMe drives, plan migration away from Ceph and toward **local per-node ZFS storage with scheduled Proxmox replication and backups**. This should reduce write amplification, remove Ceph's dependency on the USB storage network, and simplify day-to-day operation.

Do not remove all OSDs at once. The next engineering task should be a staged migration plan:
1. Confirm all VMs/CTs and current storage placement.
2. Decide ZFS pool names, datasets, compression, and replication intervals.
3. Migrate or back up workloads from one node.
4. Remove that node's OSD cleanly.
5. Reuse the NVMe as local ZFS.
6. Validate VM storage and backup/replication workflow.
7. Repeat node by node.
