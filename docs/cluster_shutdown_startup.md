# Operational Guide: Cluster Shutdown & Startup

This guide provides the standard operating procedure (SOP) for safely taking the Proxmox and Ceph cluster offline and bringing it back online.

## 1. Safety Checklist (Before Shutdown)
- [ ] **Stop all Workloads**: Ensure no VMs or LXC containers are running.
- [ ] **Verify Backup**: Ensure critical data is backed up to external storage (e.g., NFS).
- [ ] **Check Ceph Health**: Ideally, the cluster should be in `HEALTH_OK` or `HEALTH_WARN`. Avoid shutting down during an active rebalance unless necessary.

---

## 2. Shutdown Procedure

### Step 1: Set Ceph Maintenance Flags
Ceph will normally attempt to redistribute data if it detects a node is missing. To prevent this "panic" during a planned shutdown, set these flags:
```bash
for flag in noout nobackfill norecover norebalance; do ceph osd set $flag; done
```

### Step 2: Shutdown Proxmox Nodes
Shut down the nodes in sequence. It is best to shut down non-leader nodes first, the current **Ceph monitor leader** next, and the admin/local node (`pve0`) last.

The Ceph monitor leader can change after monitor restarts or elections. Do not hardcode `pve4` as the leader. Detect it live:

```bash
ceph quorum_status -f json
```

The Ansible shutdown playbook and `scripts/shutdown_cluster.sh` both detect the current leader dynamically. Ceph monitor name `pve` maps to inventory/admin host `pve0`.

```bash
# Example only. Actual leader may differ.
ssh root@pve1 poweroff
ssh root@pve2 poweroff
ssh root@pve3 poweroff
ssh root@pve4 poweroff  # Current leader, if detected as leader
ssh root@pve0 poweroff
```

---

## 3. Startup Procedure

### Step 1: Power On Hardware
Physically power on all nodes. Wait 3-5 minutes for Proxmox and Corosync to initialize and for the nodes to rejoin the cluster.

### Step 2: Verify Quorum
Check that both Proxmox and Ceph have quorum:
```bash
pvecm status
timeout 20s ceph mon stat
```

Do not run unbounded `ceph mon stat` during recovery automation. If monitors are down or unreachable, it can hang. The helper scripts and Ansible playbooks use bounded Ceph command timeouts.

Before clearing Ceph maintenance flags, also confirm the Realtek USB Ceph NIC recovery service is active and each node has its `10.10.10.x` interface:

```bash
ansible proxmox_nodes -m shell -a 'systemctl is-active realtek-usb-lan-recover.service; ip -br addr | grep -E "enx|10.10.10"'
```

### Step 3: Unset Maintenance Flags
Once all OSDs are reported as `up`, allow Ceph to resume normal operations:
```bash
for flag in noout nobackfill norecover norebalance; do ceph osd unset $flag; done
```

---

## 4. Automation Scripts
Two helper scripts are provided in the `scripts/` directory:
- **`scripts/shutdown_cluster.sh`**: Automates flag setting and node power-off.
- **`scripts/startup_cluster.sh`**: Automates the unsetting of flags once nodes are up. Ceph commands are bounded by `CEPH_TIMEOUT` to avoid hanging when monitors are unreachable.

Ansible equivalents:

```bash
ansible-playbook playbooks/shutdown_cluster.yml -e confirm_shutdown=true
ansible-playbook playbooks/startup_cluster.yml -e ceph_command_timeout=30
```
