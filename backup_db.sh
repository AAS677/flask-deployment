#!/bin/bash
# backup_db.sh - databases van de server bewaren op de LABVM (~/flask-backup)
#   bash backup_db.sh           backup maken (gebeurt ook automatisch elke minuut via crontab)
#   bash backup_db.sh restore   ontbrekende databases op de server terugzetten
source "$HOME/flask-deployment/scripts/common.sh"
if [ "$1" = "restore" ]; then restore_db; else backup_db; fi
