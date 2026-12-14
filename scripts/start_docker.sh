#!/bin/bash
# start_docker.sh - draait op de server: images bouwen, oude containers
# stoppen en verwijderen, nieuwe containers starten met port mapping.
# flask_app op 5050, flask_app_login op 5555 (venv gebruikt 5051 en 5556).
set -e
APP_DIR=/data/flask-deployment
sudo mkdir -p /data/db/docker
sudo chown cisco:cisco /data/db
# oude venv-versie (nohup op 5050/5555) stoppen, anders zijn de poorten bezet
pkill -f "venv/bin/python flask_app" 2>/dev/null || true

for APP in flask_app flask_app_login; do
    if [ "$APP" = "flask_app" ]; then PORT=5050; else PORT=5555; fi
    echo "== $APP: image bouwen =="
    sudo docker build -q -t "$APP" "$APP_DIR/$APP"
    echo "== $APP: oude container stoppen en verwijderen =="
    sudo docker rm -f "$APP" >/dev/null 2>&1 || true
    echo "== $APP: nieuwe container starten op poort $PORT =="
    if [ "$APP" = "flask_app_login" ]; then
        # database buiten de container (volume), blijft bewaard bij een redeployment
        sudo docker run -d --name "$APP" --restart unless-stopped -p $PORT:$PORT \
             -v /data/db/docker:/db -e DB_NAME=/db/login.db "$APP" >/dev/null
    else
        sudo docker run -d --name "$APP" --restart unless-stopped -p $PORT:$PORT "$APP" >/dev/null
    fi
done

sleep 3
sudo docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
