#!/bin/bash
# show_users.sh - gebruikers in de databases tonen (vanaf de LABVM)
#   bash show_users.sh venv     database van de venv-versie   (/data/db/login_venv.db)
#   bash show_users.sh docker   database van de Docker-versie (/data/db/docker/login.db)
#   bash show_users.sh open     beide databases kopieren en openen in DB Browser for SQLite
source "$HOME/flask-deployment/scripts/common.sh"
PY="$LOCAL/scripts/show_users.py"
case "$1" in
  venv)   echo "== venv (poort 5556 / extern 8556) ==";   srv "sudo python3 - /data/db/login_venv.db" < "$PY" ;;
  docker) echo "== Docker (poort 5555 / extern 8555) =="; srv "sudo python3 - /data/db/docker/login.db" < "$PY" ;;
  open)   srv "sudo cat /data/db/login_venv.db"    > ~/db_venv.db   2>/dev/null
          srv "sudo cat /data/db/docker/login.db"  > ~/db_docker.db 2>/dev/null
          sqlitebrowser ~/db_venv.db   >/dev/null 2>&1 &
          sqlitebrowser ~/db_docker.db >/dev/null 2>&1 &
          echo "geopend: ~/db_venv.db en ~/db_docker.db (Browse Data -> USERS)" ;;
  *)      echo "gebruik: bash show_users.sh venv|docker|open" ;;
esac
