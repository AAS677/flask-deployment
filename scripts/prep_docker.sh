#!/bin/bash
# prep_docker.sh - draait op de Linux-server (ubuntu-te).
# Wordt vanaf de LABVM gekopieerd (scp) en uitgevoerd (ssh) door deploy_docker.sh.
# 1. DNS  2. folders  3. Docker installeren  4. opslag op /data  5. service  6. git clone/pull
set -e
export DEBIAN_FRONTEND=noninteractive
REPO=${REPO:-https://github.com/AAS677/flask-deployment.git}
APP_DIR=${APP_DIR:-/data/flask-deployment}
CLEAN=${CLEAN:-0}

echo "== 1. DNS controleren =="
if ! getent hosts github.com >/dev/null; then
    sudo rm -f /etc/resolv.conf
    printf 'nameserver 8.8.8.8\nnameserver 1.1.1.1\n' | sudo tee /etc/resolv.conf >/dev/null
    echo "   DNS hersteld (8.8.8.8, 1.1.1.1)"
fi

echo "== 2. Folders =="
sudo mkdir -p /data /data/docker /data/logs
sudo chown "$USER":"$USER" /data

echo "== 3. Docker en git installeren indien nodig =="
if ! command -v docker >/dev/null 2>&1; then
    sudo apt-get -o DPkg::Lock::Timeout=600 update -qq
    sudo apt-get -o DPkg::Lock::Timeout=600 install -y -qq docker.io >/dev/null
    echo "   Docker geinstalleerd"
else
    echo "   Docker is al geinstalleerd"
fi
command -v git >/dev/null 2>&1 || sudo apt-get -o DPkg::Lock::Timeout=600 install -y -qq git >/dev/null

echo "== 4. Docker-opslag op /data (root-schijf is maar 4 GB) =="
WANTED='{"data-root": "/data/docker", "features": {"containerd-snapshotter": false}}'
if [ "$(cat /etc/docker/daemon.json 2>/dev/null)" != "$WANTED" ]; then
    sudo docker system prune -af >/dev/null 2>&1 || true
    echo "$WANTED" | sudo tee /etc/docker/daemon.json >/dev/null
    echo "   daemon.json aangepast"
fi

echo "== 5. Docker-service activeren, starten en controleren =="
sudo systemctl enable docker >/dev/null 2>&1
sudo systemctl restart docker
echo "   service: $(systemctl is-active docker) | enabled: $(systemctl is-enabled docker)"
sudo docker info --format '   {{.ServerVersion}} | root: {{.DockerRootDir}} | storage: {{.Driver}}'

echo "== 6. Laatste versie uit GitHub =="
if [ "$CLEAN" = "1" ]; then
    echo "   --clean: oude containers, images en map verwijderen"
    sudo systemctl stop venv-flask-app venv-flask-login 2>/dev/null || true
    sudo docker rm -f flask_app flask_app_login >/dev/null 2>&1 || true
    sudo docker rmi -f flask_app flask_app_login >/dev/null 2>&1 || true
    rm -rf "$APP_DIR"
fi
if [ -d "$APP_DIR/.git" ]; then
    git -C "$APP_DIR" fetch -q origin
    git -C "$APP_DIR" reset -q --hard origin/main
    echo "   git pull (bestaande clone bijgewerkt)"
else
    git clone -q "$REPO" "$APP_DIR"
    echo "   git clone $REPO"
fi
echo "   versie: $(git -C "$APP_DIR" log -1 --format='%h - %s (%cd)' --date=format:'%d/%m %H:%M')"
echo "== prep_docker klaar =="
