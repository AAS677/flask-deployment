#!/bin/bash
# deploy_docker.sh - uitvoeren op de LABVM:  bash deploy_docker.sh   (of --clean)
# 0. laatste versie op de LABVM ophalen (git pull)
# 1. prep-script naar de server kopieren en uitvoeren (Docker, service, clone/pull)
# 2. images bouwen, oude containers vervangen, nieuwe starten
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
scp -q -P $PORT scripts/prep_docker.sh $SERVER:/tmp/prep_docker.sh
ssh -p $PORT $SERVER "REPO=$REPO APP_DIR=$APP_DIR CLEAN=$CLEAN bash /tmp/prep_docker.sh"

echo "### 2. Images bouwen, oude containers vervangen, nieuwe starten"
ssh -p $PORT $SERVER "bash $APP_DIR/scripts/start_docker.sh"

echo "### 3. End-to-end test"
sleep 3
bash scripts/test_apps.sh docker
