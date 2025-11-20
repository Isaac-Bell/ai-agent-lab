# 📚 Table of Contents

1. Overview  
2. Hardware Requirements  
3. Step 1 — Install Proxmox Hypervisor  
4. Step 2 — Create AI-Only VLAN / Bridge  
5. Step 3 — Create Ubuntu VM  
6. Step 4 — Harden the VM  
7. Step 5 — Install Docker, gVisor, Firejail  
8. Step 6 — Clone This Repo  
9. Step 7 — Run Bootstrap Script  
10. Step 8 — Start the Sandboxed AI Agent  
11. Step 9 — Resetting the Workspace  
12. Architecture Diagram  
13. Security Model  
14. Next Steps  

---

# 🧩 Overview

The goal: **run AI agents on your home lab WITHOUT allowing them to access or modify anything outside a controlled sandbox**.

This setup provides:

- Hypervisor isolation  
- Network segmentation (VLAN)  
- Hardened Ubuntu VM  
- Docker containers with no privileges  
- gVisor syscall sandbox  
- Firejail sandbox (optional)  
- Read-only root filesystem  
- Dedicated writable workspace only  
- Snapshot + rollback  

---

# 🛠 Hardware Requirements

- CPU with virtualization (Intel VT‑x / AMD‑V)  
- 16–64 GB RAM  
- SSD/NVMe storage (ZFS recommended)  
- Ethernet (for VLANs)  

---

# 🚀 Step 1 — Install Proxmox Hypervisor

Download Proxmox VE:  
🔗 https://www.proxmox.com/en/downloads

1. Flash ISO to USB using **Rufus** or **Balena Etcher**  
2. Boot from USB  
3. Install Proxmox  
4. Choose:  
   - **ZFS RAID1** (recommended — snapshots, rollback, protection)  
5. Once installed, access:  

```
https://YOUR_IP:8006
```

Login with `root` + the password you set.

---

# 🌐 Step 2 — Create an AI-Only VLAN / Bridge

We will create a **network the AI agents cannot escape**, with no access to:

- your home LAN  
- your router  
- your NAS  
- other servers  
- IoT devices  

### ✔️ Create a new isolated bridge:

Proxmox UI →  
**Datacenter → Node → System → Network → Create → Linux Bridge**

- Name: `vmbr1`  
- IPv4/CIDR: **None**  
- IPv6: None  
- Bridge ports: *empty* (important)  

### ✔️ (Optional but recommended) Add VLAN tag 10

Create → Linux VLAN  
- Name: `vmbr1.10`  
- Bridge: `vmbr1`  
- VLAN Tag: `10`

### ✔️ Firewall rule (important)  
Block AI VLAN → LAN:

```
DROP 10.10.10.0/24 → 192.168.1.0/24
ALLOW 10.10.10.0/24 → WAN
```

This ensures your AI VM **cannot interact with your LAN**, but can access the internet if you want.

---

# 🖥 Step 3 — Create Ubuntu 24.04 VM

Proxmox → Create VM

Recommended settings:

- OS: Ubuntu Server 24.04  
- CPU: 4–8 cores  
- RAM: 16–32 GB  
- Storage: 50–200 GB (ZFS thin-provisioned)  
- Network:  
  - Bridge: `vmbr1` or `vmbr1.10`  
  - VLAN tag: 10 (if using VLANs)

Install Ubuntu normally.

---

# 🔐 Step 4 — Harden the VM

SSH into the VM:

### ✔ Disable root SSH & password logins

Edit config:

```bash
sudo nano /etc/ssh/sshd_config
```

Set:

```
PermitRootLogin no
PasswordAuthentication no
```

Restart:

```bash
sudo systemctl restart ssh
```

### ✔ Enable UFW firewall

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow ssh
sudo ufw enable
```

---

# 🐳 Step 5 — Install Docker + gVisor + Firejail

Although the bootstrap script handles this, the manual instructions are below.

### Install Docker

```bash
curl -fsSL https://get.docker.com | bash
sudo usermod -aG docker $USER
```

### Install gVisor

```bash
sudo apt install -y gvisor
```

Configure Docker runtime:

```bash
sudo mkdir -p /etc/docker
sudo nano /etc/docker/daemon.json
```

Paste:

```json
{
  "runtimes": {
    "runsc": {
      "path": "/usr/bin/runsc"
    }
  },
  "default-runtime": "runsc"
}
```

Restart Docker:

```bash
sudo systemctl restart docker
```

### Install Firejail

```bash
sudo apt install firejail -y
```

---

# 📦 Step 6 — Clone This Repo

```bash
git clone https://github.com/your-username/ai-agent-lab.git
cd ai-agent-lab
```

Or copy it into your VM by SFTP/WinSCP.

---

# ⚙️ Step 7 — Run Bootstrap Script

This installs:

- Docker  
- gVisor  
- Firejail  
- UFW  
- Workspace directory  

Run:

```bash
chmod +x scripts/bootstrap-ubuntu.sh
./scripts/bootstrap-ubuntu.sh
```

Log out and log back in after it completes.

---

# 🤖 Step 8 — Start the Sandboxed Agent

Start container:

```bash
./scripts/start-agent.sh
```

Container characteristics:

- read-only root filesystem  
- gVisor runtime  
- no new privileges  
- `/tmp` is tmpfs  
- only `/workspace` can be written to  
- internal-only network (`agent-net`)  

### Open a shell in the agent:

```bash
docker exec -it ai-agent /bin/bash
```

Inside the agent:

```
/workspace
```

is the *only* writable area.

---

# 🧹 Step 9 — Resetting the Workspace

Clear everything the agent has created:

```bash
./scripts/reset-workspace.sh
```

This wipes:

```
workspace/
```

but leaves everything else intact.

---

# 🧠 Architecture Diagram

```
                 HOME NETWORK (Normal LAN)
                     |               
              [Router / Firewall]
                     |
        -------------------------------------------------
        |                                               |
   Normal LAN                                 AI Agent VLAN
  (192.168.1.x)                                (10.10.10.x)
        |                                               |
    Your PC                                     Proxmox Host
                                                      |
                                                  vmbr1.10
                                                      |
                                              Ubuntu 24.04 VM
                                                      |
                                                Docker Engine
                                               (runtime=runsc)
                                                      |
                                           ai-agent-lab Repository
                                                      |
                                        docker-compose → agent container
                                                      |
                        read-only FS + writable /workspace + isolated net
```

---

# 🔐 Security Model

### The AI agent CANNOT:

- Access your LAN  
- Contact your router  
- Scan devices  
- Reach home PCs or NAS  
- Escape the container  
- Escape gVisor sandbox  
- Modify system files  
- Persist malware  
- Write outside `/workspace`  
- Escalate privileges  
- Access host filesystem  
- Connect to other VMs  
- Access SMB/NFS/SSH/RDP  
- Access Docker socket  

### The AI agent CAN:

- Execute Python/Node/LLM code  
- Write to `/workspace`  
- Use CPU/RAM inside VM  
- (Optional) Access the Internet  
- Be easily monitored and reset  

---

# 🎯 Next Steps

You may now:

- Add Ollama container for local LLMs  
- Add Python agents (AutoGen, LangChain, smolagents, etc.)  
- Add an HTTP proxy for monitoring traffic  
- Snapshot your VM for safe rollback  
- Scale out multiple agent VMs  
- Add GPU passthrough for fast inference  