#!/bin/bash
# show_users.sh - uitvoeren op de LABVM: toont de gebruikers in de database
# gebruik: bash show_users.sh venv     (server, venv-deployment)
#          bash show_users.sh docker   (server, Docker-deployment, volume /data/db/docker)
#          bash show_users.sh labvm    (lokale test in de LABVM)
SERVER=cisco@192.168.80.70
PORT=2224
cd "$(dirname "$0")"
case "$1" in
  venv)   ssh -p $PORT $SERVER "python3 - /data/db/login_venv.db" < scripts/show_users.py ;;
  docker) ssh -p $PORT $SERVER "sudo python3 - /data/db/docker/login.db" < scripts/show_users.py ;;
  labvm)  python3 scripts/show_users.py flask_app_login/login.db ;;
  *)      echo "gebruik: bash show_users.sh venv|docker|labvm" ;;
esac
