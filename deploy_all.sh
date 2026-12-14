#!/bin/bash
# deploy_all.sh - ÉÉN commando op de LABVM dat alles (opnieuw) opbouwt:
#   bash deploy_all.sh            normale deployment / herstel na een reset
#   bash deploy_all.sh --clean    alles op de server verwijderen en volledig opnieuw opbouwen
# Docker: flask_app 5050 (extern 8000), flask_app_login 5555 (extern 8555)
# venv  : flask_app 5051 (extern 8001), flask_app_login 5556 (extern 8556)
# Werkt ook alleen: als ~/flask-deployment ontbreekt, wordt de repo eerst gecloned.
set -e
REPO=https://github.com/AAS677/flask-deployment.git
LOCAL=$HOME/flask-deployment
OPT_CLEAN=0; [ "$1" = "--clean" ] && OPT_CLEAN=1

echo "### 0. LABVM: laatste versie uit GitHub ophalen"
if [ ! -d "$LOCAL/.git" ]; then
    git clone -q "$REPO" "$LOCAL" && echo "   git clone $REPO -> $LOCAL"
fi
source "$LOCAL/scripts/common.sh"
labvm_repo

echo "### 1. Server: bereikbaarheid en toegang (SSH-sleutel, sudo)"
wacht_op_server
toegang

echo "### 2. Backup van de databases naar de LABVM ($BACKUP)"
backup_db

echo "### 3. Router-1: Static PAT controleren (netmiko)"
router_nat

echo "### 4. Prep-script Docker (DNS, Docker, service, git clone/pull)"
CLEAN=$OPT_CLEAN prep prep_docker.sh

echo "### 5. Prep-script venv (software, venv + requirements, firewall)"
CLEAN=0 prep prep_venv.sh

echo "### 6. Databases terugzetten uit de backup (indien weg)"
restore_db

echo "### 7. Apps starten: Docker-containers en venv-services"
srv "bash $APP_DIR/scripts/start_docker.sh"
srv "bash $APP_DIR/scripts/start_venv.sh"

echo "### 8. End-to-end test"
sleep 2
bash "$LOCAL/scripts/test_apps.sh" all

echo "### 9. Gebruikers in de databases"
bash "$LOCAL/show_users.sh" docker
bash "$LOCAL/show_users.sh" venv

echo "### 10. Automatische backup"
cron_backup
echo "### KLAAR"
