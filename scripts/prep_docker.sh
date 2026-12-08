#!/bin/bash
# prep_docker.sh - draait op de server: folders, Docker installeren indien nodig,
# opslag naar /data verplaatsen, service activeren, starten en controleren.
set -e
export DEBIAN_FRONTEND=noninteractive

echo "== 1. Folders =="
sudo mkdir -p /data /data/docker
sudo chown "$USER":"$USER" /data

echo "== 2. Docker installeren indien nodig =="
if ! command -v docker >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq docker.io git
else
    echo "   Docker is al geinstalleerd"
fi

echo "== 3. Docker-opslag op /data (root-schijf is maar 4 GB) =="
WANTED='{"data-root": "/data/docker", "features": {"containerd-snapshotter": false}}'
if [ "$(cat /etc/docker/daemon.json 2>/dev/null)" != "$WANTED" ]; then
    # oude images/build-cache op de root-schijf opruimen
    sudo docker system prune -af >/dev/null 2>&1 || true
    sudo docker builder prune -af >/dev/null 2>&1 || true
    echo "$WANTED" | sudo tee /etc/docker/daemon.json >/dev/null
    echo "   daemon.json aangepast"
fi

echo "== 4. Docker-service activeren en starten =="
sudo systemctl enable docker >/dev/null 2>&1
sudo systemctl restart docker

echo "== 5. Controle =="
systemctl is-active docker
sudo docker --version
sudo docker info --format 'Docker root dir: {{.DockerRootDir}} | storage: {{.Driver}}'
df -h / /data | awk '{print "   "$0}'
echo "== prep_docker klaar =="
