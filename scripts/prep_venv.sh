#!/bin/bash
# prep_venv.sh - draait op de Linux-server (ubuntu-te)
# Maakt de folders, installeert de benodigde software, maakt per app een venv
# en installeert de dependencies uit requirements.txt.
set -e
APP_DIR=/data/flask-deployment

echo "== 1. Software installeren (git, python3-venv, ufw) =="
sudo apt-get update -qq
sudo apt-get install -y -qq git python3-venv python3-pip ufw

echo "== 2. Folders =="
sudo mkdir -p /data /data/logs
sudo chown -R "$USER":"$USER" /data

echo "== 3. Venv + dependencies per app =="
for APP in flask_app flask_app_login; do
    cd "$APP_DIR/$APP"
    [ -d venv ] || python3 -m venv venv
    ./venv/bin/pip install -q --upgrade pip
    ./venv/bin/pip install -q -r requirements.txt
    echo "   $APP: venv OK"
done

echo "== 4. Firewall (ufw) =="
sudo ufw allow 22/tcp   >/dev/null
sudo ufw allow 5050/tcp >/dev/null
sudo ufw allow 5555/tcp >/dev/null
sudo ufw --force enable >/dev/null
sudo ufw status | head -8
echo "== prep_venv klaar =="
