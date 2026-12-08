#!/bin/bash
# prep_docker.sh - draait op de server: folders, Docker installeren indien nodig,
# service activeren, starten en controleren.
set -e
echo "== 1. Folders =="
sudo mkdir -p /data /data/docker
sudo chown "$USER":"$USER" /data

echo "== 2. Docker installeren indien nodig =="
if ! command -v docker >/dev/null 2>&1; then
    sudo apt-get update -qq
    sudo apt-get install -y -qq docker.io git
    echo '{"data-root": "/data/docker"}' | sudo tee /etc/docker/daemon.json >/dev/null
else
    echo "   Docker is al geinstalleerd"
fi

echo "== 3. Docker-service activeren en starten =="
sudo systemctl enable docker >/dev/null 2>&1
sudo systemctl restart docker

echo "== 4. Controle =="
systemctl is-active docker
sudo docker --version
sudo docker info --format 'Docker root dir: {{.DockerRootDir}}'
echo "== prep_docker klaar =="
