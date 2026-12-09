#!/bin/bash
# start_venv.sh - draait op de server: oude processen stoppen, apps starten in de venv
APP_DIR=/data/flask-deployment
mkdir -p /data/logs /data/db

echo "== Oude apps stoppen (venv-processen en eventuele Docker-containers) =="
if command -v docker >/dev/null 2>&1; then
    sudo docker rm -f flask_app flask_app_login >/dev/null 2>&1 || true
fi
pkill -f "flask_app.py" 2>/dev/null || true
pkill -f "flask_app_login.py" 2>/dev/null || true
sleep 1

echo "== Apps starten in de venv (achtergrond) =="
cd "$APP_DIR/flask_app"
nohup ./venv/bin/python flask_app.py > /data/logs/flask_app.log 2>&1 &
cd "$APP_DIR/flask_app_login"
DB_NAME=/data/db/login_venv.db nohup ./venv/bin/python flask_app_login.py > /data/logs/flask_app_login.log 2>&1 &
sleep 3

echo "== Controle =="
echo "   database login-app: /data/db/login_venv.db"
ss -tlnp | grep -E ':5050|:5555' || echo "!! apps luisteren niet, zie /data/logs"
