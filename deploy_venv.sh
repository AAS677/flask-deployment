#!/bin/bash
# deploy_venv.sh - uitvoeren op de LABVM:  bash deploy_venv.sh   (of --clean)
# 0. laatste versie op de LABVM ophalen (git pull)
# 1. prep-script naar de server kopieren en uitvoeren (clone/pull, venv, firewall)
# 2. beide apps starten in de venv
# 3. end-to-end test
# --clean: alles op de server eerst verwijderen en volledig opnieuw opbouwen
# Dit script werkt ook alleen: als ~/flask-deployment ontbreekt, wordt de repo eerst gecloned.
set -e
SERVER=cisco@192.168.80.70
PORT=2224
REPO=https://github.com/AAS677/flask-deployment.git
APP_DIR=/data/flask-deployment
CLEAN=0; [ "$1" = "--clean" ] && CLEAN=1
LOCAL=$HOME/flask-deployment

echo "### 0. LABVM: laatste versie uit GitHub ophalen"
if [ -d "$LOCAL/.git" ]; then
    git -C "$LOCAL" pull -q
    echo "   git pull in $LOCAL"
else
    git clone -q "$REPO" "$LOCAL"
    echo "   git clone $REPO -> $LOCAL"
fi
cd "$LOCAL"
echo "   versie: $(git log -1 --format='%h - %s')"

echo "### 1. Prep-script kopieren naar de server en uitvoeren"
scp -q -P $PORT scripts/prep_venv.sh $SERVER:/tmp/prep_venv.sh
ssh -p $PORT $SERVER "REPO=$REPO APP_DIR=$APP_DIR CLEAN=$CLEAN bash /tmp/prep_venv.sh"

echo "### 2. Beide apps starten in de venv"
ssh -p $PORT $SERVER "bash $APP_DIR/scripts/start_venv.sh"

echo "### 3. End-to-end test"
sleep 2
bash scripts/test_apps.sh venv
