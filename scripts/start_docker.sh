#!/bin/bash
# start_docker.sh - draait op de server: images bouwen, oude containers
# stoppen en verwijderen, nieuwe containers starten met port mapping.
set -e
APP_DIR=/data/flask-deployment

# venv-apps stoppen, anders zijn poorten 5050/5555 bezet
pkill -f "flask_app.py" 2>/dev/null || true
pkill -f "flask_app_login.py" 2>/dev/null || true

for APP in flask_app flask_app_login; do
    if [ "$APP" = "flask_app" ]; then PORT=5050; else PORT=5555; fi
    echo "== $APP: image bouwen =="
    sudo docker build -q -t "$APP" "$APP_DIR/$APP"
    echo "== $APP: oude container stoppen en verwijderen =="
    sudo docker rm -f "$APP" 2>/dev/null || true
    echo "== $APP: nieuwe container starten op poort $PORT =="
    if [ "$APP" = "flask_app_login" ]; then
        # database buiten de container (volume), blijft bewaard bij een redeployment
        sudo mkdir -p /data/db/docker
        sudo docker run -d --name "$APP" --restart unless-stopped -p $PORT:$PORT \
             -v /data/db/docker:/db -e DB_NAME=/db/login.db "$APP"
    else
        sudo docker run -d --name "$APP" --restart unless-stopped -p $PORT:$PORT "$APP"
    fi
done

sleep 3
sudo docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
