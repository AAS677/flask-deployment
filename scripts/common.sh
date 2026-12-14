#!/bin/bash
# common.sh - gedeelde instellingen en functies voor de deploy-scripts (LABVM)
SERVER=cisco@192.168.80.70
SRV_PW=cisco                      # standaard labwachtwoord van ubuntu-te (enkel voor eerste toegang na reset)
SSH_PORT=2224
EXT=192.168.80.70
REPO=https://github.com/AAS677/flask-deployment.git
APP_DIR=/data/flask-deployment
LOCAL=$HOME/flask-deployment
BACKUP=$HOME/flask-backup
SSH_OPTS="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10"

srv() { ssh $SSH_OPTS -p $SSH_PORT $SERVER "$@"; }
put() { scp -q $SSH_OPTS -P $SSH_PORT "$1" "$SERVER:$2"; }

# aantal gebruikers in een lokale database-kopie
aantal() { python3 -c "import sqlite3,sys;print(sqlite3.connect(sys.argv[1]).execute('SELECT COUNT(*) FROM USERS').fetchone()[0])" "$1" 2>/dev/null || echo 0; }

labvm_repo() {
    if ! getent hosts github.com >/dev/null; then
        echo "   !! LABVM vindt github.com niet (DNS). Oplossing:"
        echo "      printf 'nameserver 10.0.2.3\n' | sudo tee /etc/resolv.conf"
        exit 1
    fi
    if [ -d "$LOCAL/.git" ]; then
        git -C "$LOCAL" pull -q && echo "   git pull in $LOCAL"
    else
        git clone -q "$REPO" "$LOCAL" && echo "   git clone $REPO -> $LOCAL"
    fi
    echo "   versie: $(git -C "$LOCAL" log -1 --format='%h - %s')"
}

wacht_op_server() {
    local n=0
    # klaar zodra SSH antwoordt (met sleutel, of "permission denied" = server nieuw, nog zonder sleutel)
    until ssh $SSH_OPTS -o BatchMode=yes -p $SSH_PORT $SERVER true 2>/dev/null || \
          ssh $SSH_OPTS -o BatchMode=yes -p $SSH_PORT $SERVER true 2>&1 | grep -qi "permission denied"; do
        n=$((n+1)); [ $n -gt 60 ] && { echo "   !! server niet bereikbaar op $EXT:$SSH_PORT"; exit 1; }
        [ $n -eq 1 ] && echo "   wachten tot ubuntu-te bereikbaar is..."
        sleep 5
    done
    echo "   ubuntu-te bereikbaar via $EXT:$SSH_PORT"
}

toegang() {
    # SSH-sleutel en sudo zonder wachtwoord; wordt automatisch opnieuw ingesteld na een reset
    if ssh $SSH_OPTS -o BatchMode=yes -p $SSH_PORT $SERVER "sudo -n true" 2>/dev/null; then
        echo "   SSH-sleutel en sudo OK"; return
    fi
    echo "   server is nieuw of gereset: SSH-sleutel en sudo opnieuw instellen"
    [ -f ~/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N "" -f ~/.ssh/id_ed25519
    if command -v sshpass >/dev/null 2>&1; then
        sshpass -p "$SRV_PW" ssh-copy-id $SSH_OPTS -p $SSH_PORT $SERVER >/dev/null 2>&1
    else
        echo "   (geef eenmalig het wachtwoord van de server: $SRV_PW)"
        ssh-copy-id $SSH_OPTS -p $SSH_PORT $SERVER >/dev/null
    fi
    srv "echo '$SRV_PW' | sudo -S -p '' sh -c \"echo 'cisco ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/cisco\""
    srv "sudo -n true" && echo "   SSH-sleutel en sudo OK"
}

# naam op de LABVM : pad op de server
DBS="login_venv.db:/data/db/login_venv.db login_docker.db:/data/db/docker/login.db"

backup_db() {
    mkdir -p "$BACKUP"
    for paar in $DBS; do
        naam=${paar%%:*}; pad=${paar#*:}
        if srv "sudo test -s $pad" 2>/dev/null; then
            srv "sudo cat $pad" > "$BACKUP/$naam.nieuw"
            nieuw=$(aantal "$BACKUP/$naam.nieuw"); oud=$(aantal "$BACKUP/$naam")
            if [ "$nieuw" -ge "$oud" ]; then
                mv "$BACKUP/$naam.nieuw" "$BACKUP/$naam"
                echo "   backup $naam: $nieuw gebruiker(s) -> $BACKUP"
            else
                rm -f "$BACKUP/$naam.nieuw"
                echo "   backup $naam overgeslagen: server heeft minder gebruikers ($nieuw) dan de backup ($oud)"
            fi
        else
            echo "   $naam: nog geen database op de server"
        fi
    done
}

restore_db() {
    srv "sudo mkdir -p /data/db/docker && sudo chown cisco:cisco /data/db"
    for paar in $DBS; do
        naam=${paar%%:*}; pad=${paar#*:}
        if [ -s "$BACKUP/$naam" ] && ! srv "sudo test -s $pad"; then
            put "$BACKUP/$naam" "/tmp/$naam"
            srv "sudo mv /tmp/$naam $pad && sudo chown cisco:cisco $pad"
            echo "   $naam teruggezet uit backup ($(aantal "$BACKUP/$naam") gebruiker(s))"
        fi
    done
}

router_nat() {
    if ! python3 "$LOCAL/scripts/router_nat.py" 2>/tmp/router_nat.err; then
        echo "   !! netmiko kon niet verbinden met router-1 ($(tail -1 /tmp/router_nat.err))"
        echo "      controleer de Static PAT manueel: show running-config | include nat"
    fi
}

cron_backup() {
    regel="* * * * * bash $LOCAL/backup_db.sh >/dev/null 2>&1"
    if ! crontab -l 2>/dev/null | grep -qF "backup_db.sh"; then
        (crontab -l 2>/dev/null; echo "$regel") | crontab -
        echo "   automatische backup elke minuut ingesteld (crontab)"
    else
        echo "   automatische backup (crontab) staat al aan"
    fi
}

# prep-script naar de server kopieren en uitvoeren
prep() {
    put "$LOCAL/scripts/$1" "/tmp/$1"
    srv "REPO=$REPO APP_DIR=$APP_DIR CLEAN=${CLEAN:-0} bash /tmp/$1"
}
