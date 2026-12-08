#!/bin/bash
# start_venv.sh - draait op de server: oude processen stoppen, apps starten in de venv
APP_DIR=/data/flask-deployment
mkdir -p /data/logs

echo "== Oude apps stoppen =="
pkill -f "flask_app.py" 2>/dev/null || true
pkill -f "flask_app_login.py" 2>/dev/null || true
sleep 1

echo "== Apps starten in de venv (achtergrond) =="
cd "$APP_DIR/flask_app"
nohup ./venv/bin/python flask_app.py > /data/logs/flask_app.log 2>&1 &
cd "$APP_DIR/flask_app_login"
nohup ./venv/bin/python flask_app_login.py > /data/logs/flask_app_login.log 2>&1 &
sleep 3

echo "== Controle =="
ss -tlnp | grep -E ':5050|:5555' || echo "!! apps luisteren niet, zie /data/logs"
