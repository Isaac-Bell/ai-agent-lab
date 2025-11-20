#!/usr/bin/env bash
set -euo pipefail

echo "[+] Updating system..."
sudo apt update && sudo apt upgrade -y

echo "[+] Installing base packages..."
sudo apt install -y \
  ca-certificates \
  curl \
  gnupg \
  lsb-release \
  ufw \
  firejail \
  gvisor

echo "[+] Setting up Docker (official repo)..."
if ! command -v docker >/dev/null 2>&1; then
  # Docker GPG key & repo
  sudo install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo \
    "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
    $(lsb_release -cs) stable" | \
    sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

  sudo apt update
  sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
else
  echo "[i] Docker already installed, skipping install."
fi

echo "[+] Adding current user to docker group..."
sudo usermod -aG docker "$USER"

echo "[+] Configuring Docker to use gVisor (runsc) as default runtime..."
sudo mkdir -p /etc/docker

DOCKER_DAEMON_JSON="/etc/docker/daemon.json"

if [ -f "$DOCKER_DAEMON_JSON" ]; then
  echo "[!] /etc/docker/daemon.json already exists."
  echo "    Please manually merge the following snippet into it:"
  cat <<'JSON_SNIPPET'
{
  "runtimes": {
    "runsc": {
      "path": "/usr/bin/runsc"
    }
  },
  "default-runtime": "runsc"
}
JSON_SNIPPET
else
  cat <<'JSON' | sudo tee "$DOCKER_DAEMON_JSON" > /dev/null
{
  "runtimes": {
    "runsc": {
      "path": "/usr/bin/runsc"
    }
  },
  "default-runtime": "runsc"
}
JSON
fi

echo "[+] Restarting Docker..."
sudo systemctl enable docker
sudo systemctl restart docker

echo "[+] Configuring UFW firewall..."
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Allow SSH (adjust port if non-standard)
sudo ufw allow ssh

# Enable if not already
yes | sudo ufw enable || true

echo "[+] Creating workspace directory..."
mkdir -p "$(pwd)/workspace"

echo "[+] Bootstrap complete."
echo "    -> Log out and back in (or reboot) so docker group membership applies."
echo "    -> Then run: ./scripts/start-agent.sh"
