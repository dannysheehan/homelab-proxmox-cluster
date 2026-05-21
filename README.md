# Proxmox & Ceph Cluster Management

This repository contains documentation, runbooks, and diagnostic scripts for managing a 5-node Proxmox VE cluster with Ceph distributed storage.

## 🚀 Overview
The cluster consists of 5 nodes (`pve0`-`pve4`) utilizing NVMe OSDs and a dedicated Ceph network via USB Ethernet adapters. 

---

## 📁 Repository Structure

### **[docs/](docs/)**
- **[Cluster Architecture](docs/cluster_architecture.md)**: Detailed breakdown of nodes, networking, and storage layout.
- **[Storage Strategy Comparison](docs/storage_strategy_comparison.md)**: **IMPORTANT** Analysis of Ceph vs. NFS vs. Local storage for this hardware.
- **[Shutdown & Startup](docs/cluster_shutdown_startup.md)**: **CRITICAL** guide for safely powering off the cluster.
- **[Ceph Runbook](docs/ceph_runbook.md)**: Operational guide for recovering from disk and network failures.
- **[Hardware Audit](docs/hardware_audit.md)**: Deep dive into the SMART health of the OSD drives.
- **[Walkthrough May 2026](docs/walkthrough_may_2026.md)**: History of the systemic hardware recovery incident.

### **[scripts/](scripts/)**
- **`shutdown_cluster.sh`**: Automates safe shutdown with maintenance flags.
- **`startup_cluster.sh`**: Automates maintenance flag cleanup after boot.
- **`cluster_diag.sh`**: A comprehensive diagnostic script to be run across all nodes.
- **`check_ceph_health.sh`**: Quick check for PG inconsistencies and OSD health.

---

## 🛠️ Quick Start (Maintenance)

### **To Safely Shut Down the Cluster:**
```bash
./scripts/shutdown_cluster.sh
```

### **To Resume Normal Operations (After Powering On):**
```bash
./scripts/startup_cluster.sh
```

## ⚠️ Important Considerations
- **Hardware**: For Ceph OSDs, avoid budget DRAM-less NVMe drives.
- **Networking**: USB Ethernet adapters are prone to "carrier flapping."
