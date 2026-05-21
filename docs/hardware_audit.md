# Detailed Hardware Health Audit (May 2026)

This document provides a deep dive into the SMART health of the five Fanxiang S501Q NVMe drives used as Ceph OSDs.

## 1. Audit Methodology
The following command was executed on each node to extract the critical NVMe health indicators:

```bash
smartctl -a /dev/nvme0n1 | grep -E 'Critical Warning|Media and Data Integrity Errors|Percentage Used|Available Spare'
```

### Key Metrics Explained:
- **Critical Warning**: Should always be `0x00`. Any other value (like `0x01` for temperature or `0x04` for media reliability) is an immediate call to replace the drive.
- **Media and Data Integrity Errors**: The most important stat for Ceph. This counts occurrences where the controller detected an unrecovered data integrity error.
- **Percentage Used**: A percentage-based estimate of the consumed endurance of the drive.
- **Available Spare**: The remaining "reserve" flash blocks. When this hits 0%, the drive can no longer replace bad sectors and will likely become read-only.

## 2. Raw Data Breakdown

| Node | Critical Warning | Media Errors | Wear % | Spare Remaining |
| :--- | :--- | :--- | :--- | :--- |
| **pve0** | 0x00 | 13 | 37% | 100% |
| **pve1** | 0x00 | 57 | 23% | 100% |
| **pve2** | 0x00 | 27 | 22% | 100% |
| **pve3** | 0x00 | 56 | 17% | 100% |
| **pve4** | 0x00 | 48 | 23% | 100% |

## 3. Detailed Analysis of Failure
The high number of **Media and Data Integrity Errors** across **all** drives suggests a systemic issue with this specific batch or model of Fanxiang drives when subjected to the high-concurrency write patterns of Ceph.

While none of the drives have triggered a "Critical Warning" yet, the data inconsistencies we repaired today were caused by the drives returning `EIO` (I/O error) when Ceph tried to read data for scrubs. 

### **The "Pve0" Anomaly**
`pve0` has significantly higher wear (**37%**) than the other nodes. This is likely because `pve0` is often the first node in the cluster and may be handling more frequent metadata updates, monitor logs, or small-block writes that consume flash endurance faster.

## 4. Replacement Strategy
1. **Immediate**: Replace **pve1** and **pve3**.
2. **Short-term**: Replace **pve4** and **pve2**.
3. **Long-term**: Monitor **pve0** for its wear level, though it is currently the most stable in terms of read errors.
