#!/bin/bash
# deploy_venv.sh - uitvoeren op de LABVM
# Haalt de laatste versie uit GitHub op de server, voert het prep-script uit
# en start beide apps in de venv. Geen manuele tussenstappen.
SERVER=cisco@192.168.80.70
PORT=2224
REPO=https://github.com/AAS677/flask-deployment.git
APP_DIR=/data/flask-deployment

echo "### 1. Laatste versie uit GitHub ophalen op de server"
ssh -p $PORT $SERVER "sudo apt-get install -y -qq git >/dev/null 2>&1; sudo mkdir -p /data && sudo chown \$USER:\$USER /data;
  if [ -d $APP_DIR/.git ]; then cd $APP_DIR && git pull; else git clone $REPO $APP_DIR; fi"

echo "### 2. Prep-script uitvoeren"
ssh -p $PORT $SERVER "bash $APP_DIR/scripts/prep_venv.sh"

echo "### 3. Apps starten in de venv"
ssh -p $PORT $SERVER "bash $APP_DIR/scripts/start_venv.sh"

echo "### 4. Externe test (via Static PAT)"
sleep 2
curl -s http://192.168.80.70:8000 | grep -E "Versie|Called via" 
curl -s http://192.168.80.70:8555 | grep -o "<title>.*</title>"
