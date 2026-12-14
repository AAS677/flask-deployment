#!/bin/bash
# start_venv.sh - draait op de server: beide apps in de venv als systemd-service
# flask_app op poort 5051, flask_app_login op poort 5556 (Docker gebruikt 5050 en 5555).
# Als service starten ze automatisch opnieuw na een herstart van de server.
APP_DIR=/data/flask-deployment
sudo mkdir -p /data/logs /data/db
sudo chown cisco:cisco /data/logs /data/db

echo "== Oude venv-processen stoppen =="
sudo systemctl stop venv-flask-app venv-flask-login 2>/dev/null || true
pkill -f "venv/bin/python flask_app" 2>/dev/null || true   # oude versie (nohup, poort 5050/5555)
pkill -f "venv/bin/flask --app" 2>/dev/null || true        # manueel gestarte venv-apps

maak_service() {   # naam app poort extra-omgeving
    sudo tee /etc/systemd/system/$1.service >/dev/null <<EOF
[Unit]
Description=$2 in venv op poort $3
After=network-online.target
RequiresMountsFor=/data

[Service]
User=cisco
WorkingDirectory=$APP_DIR/$2
Environment=$4
ExecStart=$APP_DIR/$2/venv/bin/flask --app $2 run --host 0.0.0.0 --port $3
Restart=always

[Install]
WantedBy=multi-user.target
EOF
}

echo "== Services maken en starten =="
maak_service venv-flask-app   flask_app       5051 "PYTHONUNBUFFERED=1"
maak_service venv-flask-login flask_app_login 5556 "DB_NAME=/data/db/login_venv.db"
sudo systemctl daemon-reload
sudo systemctl enable venv-flask-app venv-flask-login >/dev/null 2>&1
sudo systemctl restart venv-flask-app venv-flask-login
sleep 3

echo "== Controle =="
echo "   venv-flask-app:   $(systemctl is-active venv-flask-app)   (poort 5051)"
echo "   venv-flask-login: $(systemctl is-active venv-flask-login)   (poort 5556, database /data/db/login_venv.db)"
ss -tlnp | grep -E ':5051|:5556' || echo "!! venv-apps luisteren niet: journalctl -u venv-flask-login"
