#!/bin/bash
# deploy_docker.sh - Docker-deployment vanaf de LABVM:  bash deploy_docker.sh  (of --clean)
# flask_app 5050 (extern 8000), flask_app_login 5555 (extern 8555)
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

echo "### 5. Database terugzetten uit de backup (indien weg)"
restore_db

echo "### 6. Images bouwen, oude containers vervangen, nieuwe starten"
srv "bash $APP_DIR/scripts/start_docker.sh"

echo "### 7. End-to-end test"
sleep 3
bash "$LOCAL/scripts/test_apps.sh" docker
bash "$LOCAL/show_users.sh" docker
