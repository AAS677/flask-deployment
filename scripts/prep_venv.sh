#!/bin/bash
# prep_venv.sh - draait op de Linux-server (ubuntu-te).
# Wordt vanaf de LABVM gekopieerd (scp) en uitgevoerd (ssh) door deploy_venv.sh.
# 1. DNS  2. software  3. folders  4. git clone/pull  5. venv + requirements  6. firewall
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
getent hosts github.com | head -1

echo "== 2. Software installeren (git, python3-venv, pip, ufw) =="
# enkel installeren wat ontbreekt; wachten als apt bezig is (automatische updates na het opstarten)
APT="sudo apt-get -o DPkg::Lock::Timeout=600"
if ! dpkg -s git python3-venv python3-pip ufw >/dev/null 2>&1; then
    $APT update -qq
    $APT install -y -qq git python3-venv python3-pip ufw >/dev/null
else
    echo "   alles al geinstalleerd"
fi
echo "   $(git --version) | $(python3 --version)"

echo "== 3. Folders =="
sudo mkdir -p /data /data/logs
sudo chown "$USER":"$USER" /data /data/logs
echo "   $APP_DIR en /data/logs"

echo "== 4. Laatste versie uit GitHub =="
if [ "$CLEAN" = "1" ]; then
    echo "   --clean: oude apps stoppen en map verwijderen"
    sudo systemctl stop venv-flask-app venv-flask-login 2>/dev/null || true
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

echo "== 5. Venv + dependencies per app =="
for APP in flask_app flask_app_login; do
    cd "$APP_DIR/$APP"
    [ -d venv ] || python3 -m venv venv
    ./venv/bin/pip install -q --upgrade pip
    ./venv/bin/pip install -q -r requirements.txt
    echo "   $APP: venv OK ($(./venv/bin/pip list 2>/dev/null | grep -ci flask) flask-package)"
done

echo "== 6. Firewall (ufw) =="
sudo ufw allow 22/tcp   >/dev/null
sudo ufw allow 5050/tcp >/dev/null
sudo ufw allow 5555/tcp >/dev/null
sudo ufw allow 5051/tcp >/dev/null
sudo ufw allow 5556/tcp >/dev/null
sudo ufw --force enable >/dev/null
sudo ufw status | grep -E "Status|ALLOW" | grep -v v6
echo "== prep_venv klaar =="
