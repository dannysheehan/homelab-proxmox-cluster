# Proxmox & Ceph Cluster Management

This repository contains documentation, runbooks, Ansible playbooks, and diagnostic scripts for managing a 5-node Proxmox VE cluster. The current cluster still runs Ceph, but the recommended next architecture is per-node local NVMe storage with ZFS and scheduled replication/backups.

## 🚀 Overview
The cluster consists of 5 nodes (`pve0`-`pve4`) currently utilizing Fanxiang S501Q NVMe drives as Ceph OSDs and a dedicated Ceph network via Realtek USB Ethernet adapters.

June 2026 operational findings:
- Ceph is functional again after recovering the Realtek USB adapters from storage mode (`0bda:8151`) into Ethernet mode (`0bda:8156`).
- All five NVMe OSD drives pass SMART, but all report non-zero media/data integrity errors.
- The recommended next task is planning migration from Ceph OSDs to local per-node NVMe ZFS pools.

---

## 📁 Repository Structure

### **[docs/](docs/)**
- **[Cluster Architecture](docs/cluster_architecture.md)**: Detailed breakdown of nodes, networking, and storage layout.
- **[Storage Strategy Comparison](docs/storage_strategy_comparison.md)**: **IMPORTANT** Analysis of Ceph vs. NFS vs. Local storage for this hardware.
- **[Shutdown & Startup](docs/cluster_shutdown_startup.md)**: **CRITICAL** guide for safely powering off the cluster.
- **[Ceph Runbook](docs/ceph_runbook.md)**: Operational guide for recovering from disk and network failures.
- **[Hardware Audit](docs/hardware_audit.md)**: Deep dive into the SMART health of the OSD drives.
- **[Local NVMe ZFS Migration Plan](docs/local_nvme_zfs_migration_plan.md)**: Planning notes for moving from Ceph to per-node local ZFS storage.
- **[Walkthrough May 2026](docs/walkthrough_may_2026.md)**: History of the systemic hardware recovery incident.

### **[scripts/](scripts/)**
- **`shutdown_cluster.sh`**: Automates safe shutdown with maintenance flags.
- **`startup_cluster.sh`**: Automates maintenance flag cleanup after boot.
- **`cluster_diag.sh`**: A comprehensive diagnostic script to be run across all nodes.
- **`check_ceph_health.sh`**: Quick check for PG inconsistencies and OSD health.

### **[inventory/](inventory/) and [playbooks/](playbooks/)**
- **`inventory/hosts.yml`**: Static Ansible inventory for the physical Proxmox nodes (`pve0`-`pve4`).
- **`playbooks/general_health.yml`**: General reachability, Proxmox, Ceph, disk, mount, and network health checks.
- **`playbooks/cluster_diag.yml`**: Runs `scripts/cluster_diag.sh` across all Proxmox nodes.
- **`playbooks/check_ceph_health.yml`**: Runs `scripts/check_ceph_health.sh` from `pve0`.
- **`playbooks/startup_cluster.yml`**: Runs `scripts/startup_cluster.sh` from `pve0`.
- **`playbooks/shutdown_cluster.yml`**: Ordered cluster shutdown with an explicit confirmation guard and live Ceph monitor leader detection.
- **`playbooks/install_realtek_usb_ceph_fix.yml`**: Installs a boot-time recovery service for Realtek USB Ceph NICs that appear as storage devices.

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

## Ansible Usage

The Ansible inventory logs in as `root` to:

- `pve0.home.ftmon.org`
- `pve1.home.ftmon.org`
- `pve2.home.ftmon.org`
- `pve3.home.ftmon.org`
- `pve4.home.ftmon.org`

These playbooks use only `ansible.builtin`. If a collection or role is added later, pin it in `requirements.yml` to an upstream Git commit SHA and install with `--no-deps`. Do not install from Ansible Galaxy.

Run diagnostics across all nodes:
```bash
ansible-playbook playbooks/cluster_diag.yml
```

Run general health checks across Proxmox, Ceph, mounts, disks, and node networking:
```bash
ansible-playbook playbooks/general_health.yml
```

Install the boot-time recovery service for Realtek USB Ceph NICs that appear as `0bda:8151` storage devices:
```bash
ansible-playbook playbooks/install_realtek_usb_ceph_fix.yml
```

Check Ceph health from `pve0`:
```bash
ansible-playbook playbooks/check_ceph_health.yml
```

After powering the cluster back on, clear Ceph maintenance flags from `pve0`:
```bash
ansible-playbook playbooks/startup_cluster.yml
```

If Ceph is slow to respond during startup, adjust the bounded Ceph command timeout:
```bash
ansible-playbook playbooks/startup_cluster.yml -e ceph_command_timeout=60
```

You can also use the script environment variable form:
```bash
CEPH_TIMEOUT=5 ansible-playbook playbooks/startup_cluster.yml
```

Safely shut down the cluster. This requires explicit confirmation:
```bash
ansible-playbook playbooks/shutdown_cluster.yml -e confirm_shutdown=true
```

## ⚠️ Important Considerations
- **Hardware**: The current Fanxiang S501Q NVMe OSDs all pass SMART, but all have non-zero media/data integrity error counters. Prefer reducing write amplification and planning replacement.
- **Networking**: The Realtek USB Ceph adapters can boot as USB storage devices (`0bda:8151`) instead of NICs. Keep `realtek-usb-lan-recover.service` enabled while Ceph remains in use.
- **Architecture direction**: Plan migration to local per-node ZFS on NVMe with scheduled replication/backups, rather than continuing to rely on Ceph over USB NICs and consumer NVMe.

## AI-assisted development

The maintainer has used AI tools to help develop this project and update
its documentation. The maintainer decides which changes to merge and
remains responsible for the project.
