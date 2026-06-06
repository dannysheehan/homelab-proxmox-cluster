# Detailed Hardware Health Audit (Updated June 2026)

This document provides a deep dive into the SMART health of the five Fanxiang S501Q NVMe drives used as Ceph OSDs.

## 1. Audit Methodology
The following command was executed on each node to extract the critical NVMe health indicators:

```bash
smartctl -a /dev/nvme0n1
nvme smart-log /dev/nvme0n1
ceph device ls
```

### Key Metrics Explained:
- **Critical Warning**: Should always be `0x00`. Any other value (like `0x01` for temperature or `0x04` for media reliability) is an immediate call to replace the drive.
- **Media and Data Integrity Errors**: The most important stat for Ceph. This counts occurrences where the controller detected an unrecovered data integrity error.
- **Percentage Used**: A percentage-based estimate of the consumed endurance of the drive.
- **Available Spare**: The remaining "reserve" flash blocks. When this hits 0%, the drive can no longer replace bad sectors and will likely become read-only.

## 2. June 2026 NVMe OSD Health Snapshot

| Node | OSD | Serial | SMART | Critical Warning | Media Errors | Wear | Spare | Temp | Unsafe Shutdowns | Priority |
| :--- | :--- | :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **pve0** | osd.0 | FXS501Q240420210 | PASS | 0 | 13 | 37% | 100% | 43C | 19 | Monitor, highest wear |
| **pve1** | osd.1 | FXS501Q240420303 | PASS | 0 | 57 | 23% | 100% | 43-44C | 17 | Highest replacement priority |
| **pve2** | osd.2 | FXS501Q240420264 | PASS | 0 | 27 | 22% | 100% | 45C | 15 | Monitor |
| **pve3** | osd.3 | FXS501Q240420284 | PASS | 0 | 56 | 17% | 100% | 40-41C | 15 | Highest replacement priority |
| **pve4** | osd.4 | FXS501Q240420410 | PASS | 0 | 48 | 23% | 100% | 44C | 16 | Next replacement priority |

Ceph device health also reported these OSD NVMe wear values:

```text
pve:nvme0n1   osd.0  37%
pve1:nvme0n1  osd.1  23%
pve2:nvme0n1  osd.2  22%
pve3:nvme0n1  osd.3  17%
pve4:nvme0n1  osd.4  23%
```

## 3. Detailed Analysis of Failure
The non-zero **Media and Data Integrity Errors** across **all** NVMe OSD drives suggests a systemic concern with this drive model, this batch, or this workload profile. Ceph is especially hard on consumer NVMe because it combines replicated VM writes, BlueStore metadata writes, recovery/backfill, and scrubbing.

As of the June 2026 audit:
- None of the drives have triggered a SMART critical warning.
- Available spare remains 100% on all drives.
- Temperatures are acceptable.
- No current kernel NVMe I/O errors were observed in recent `dmesg`.
- Ceph was `HEALTH_OK` after the Realtek USB NIC recovery and scrub progress.

This means there is no immediate SMART-failed drive, but the drives should not be considered ideal long-term Ceph OSD media.

### **The "Pve0" Anomaly**
`pve0` has significantly higher wear (**37%**) than the other nodes, despite having fewer media errors than `pve1`, `pve3`, and `pve4`. This may reflect workload placement, metadata activity, or historical write distribution.

## 4. Replacement Strategy
1. **Highest priority**: Replace or retire from Ceph use on **pve1** and **pve3** because they have the highest media error counters.
2. **Next priority**: Replace or retire from Ceph use on **pve4**.
3. **Monitor**: **pve2** has fewer errors but still non-zero media errors.
4. **Monitor**: **pve0** has the highest wear percentage and should be watched closely.

The preferred path is not simply replacing these drives and continuing the same Ceph design. The better next task is planning migration to local per-node NVMe ZFS pools, reducing distributed write amplification and using Proxmox replication/backups for resilience.

## 5. Boot SSD Note
Ceph device health reported high wear on two boot SATA SSDs:

```text
pve2:sda  91%
pve3:sda  92%
```

These are not the NVMe OSD drives, but they are closer to end-of-life and should be considered for replacement planning.
